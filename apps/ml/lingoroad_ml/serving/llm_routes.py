from collections.abc import AsyncIterator
import json
import os
from functools import lru_cache
from pathlib import Path
from typing import Any, Literal, NoReturn
from fastapi import APIRouter, HTTPException
from fastapi.responses import StreamingResponse
from openai import APIConnectionError, APIError, APITimeoutError, RateLimitError
from pydantic import BaseModel, Field
from lingoroad_ml.llm import advisor, rag
from lingoroad_ml.llm import exercises as ex_mod, awe as awe_mod, reading_explain as reading_explain_mod
from lingoroad_ml.llm.model_compat import clean_api_key, clean_endpoint_url, is_valid_api_key
from lingoroad_ml.llm import tutor as tutor_mod
from lingoroad_ml.llm import word_lookup as word_lookup_mod
from lingoroad_ml.serving import runtime_config

router = APIRouter()
INDEX = Path(os.environ.get("QG_RAG_INDEX", "data/corpus_index.npz"))

DEFAULT_OPENAI_BASE_URL = "https://api.openai.com/v1"
DEFAULT_GEMINI_BASE_URL = "https://generativelanguage.googleapis.com/v1beta/openai/"
_DEFAULT_LLM_TIMEOUT_SECONDS = 60.0


def resolve_active_provider(config: dict[str, str] | None = None) -> str:
    src = config if config is not None else runtime_config.get_env_snapshot()
    raw = (src.get("ACTIVE_LLM_PROVIDER") or "auto").strip().lower()
    if raw in {"gemini", "openai", "azure_openai"}:
        return raw
    return "auto"


def resolve_model_version(config: dict[str, str] | None = None) -> str:
    src = config if config is not None else runtime_config.get_env_snapshot()
    mode = resolve_active_provider(src)
    azure_key = clean_api_key(src.get("AZURE_OPENAI_API_KEY"))
    azure_endpoint = clean_endpoint_url(src.get("AZURE_OPENAI_ENDPOINT"))
    openai_key = clean_api_key(src.get("OPENAI_API_KEY"))
    gemini_key = clean_api_key(src.get("GEMINI_API_KEY"))
    configured_model = (src.get("LINGOROAD_LLM_MODEL_VERSION") or "").strip()

    if mode == "azure_openai" or (mode == "auto" and azure_key and azure_endpoint):
        return (src.get("AZURE_OPENAI_DEPLOYMENT_NAME") or "").strip() or configured_model or "gpt-4o-mini"
    if mode == "openai" or (mode == "auto" and openai_key):
        return configured_model or "gpt-4o-mini"
    if mode == "gemini" or (mode == "auto" and gemini_key):
        return configured_model or "gemini-2.5-flash"
    return configured_model or "gemini-2.5-flash"


def build_ephemeral_llm_client(config: dict[str, str]) -> tuple[Any, str, str]:
    from openai import AzureOpenAI, OpenAI

    mode = resolve_active_provider(config)
    azure_key = clean_api_key(config.get("AZURE_OPENAI_API_KEY"))
    azure_endpoint = clean_endpoint_url(config.get("AZURE_OPENAI_ENDPOINT"))
    openai_key = clean_api_key(config.get("OPENAI_API_KEY"))
    gemini_key = clean_api_key(config.get("GEMINI_API_KEY"))

    if mode == "azure_openai":
        if not (azure_key and azure_endpoint):
            raise RuntimeError("AZURE_OPENAI_API_KEY and AZURE_OPENAI_ENDPOINT are required for azure_openai.")
        api_version = (config.get("AZURE_OPENAI_API_VERSION") or "2024-08-01-preview").strip()
        return (
            AzureOpenAI(
                api_key=azure_key,
                azure_endpoint=azure_endpoint,
                api_version=api_version,
                timeout=_DEFAULT_LLM_TIMEOUT_SECONDS,
            ),
            "azure_openai",
            "gpt-4o-mini",
        )

    if mode == "openai":
        if not openai_key:
            raise RuntimeError("OPENAI_API_KEY is required for openai.")
        base_url = (config.get("OPENAI_BASE_URL") or DEFAULT_OPENAI_BASE_URL).strip()
        return (
            OpenAI(
                api_key=openai_key,
                base_url=base_url,
                timeout=_DEFAULT_LLM_TIMEOUT_SECONDS,
            ),
            "openai",
            "gpt-4o-mini",
        )

    if mode == "gemini":
        if not gemini_key:
            raise RuntimeError("GEMINI_API_KEY is required for gemini.")
        base_url = (config.get("GEMINI_BASE_URL") or DEFAULT_GEMINI_BASE_URL).strip()
        return (
            OpenAI(
                api_key=gemini_key,
                base_url=base_url,
                timeout=_DEFAULT_LLM_TIMEOUT_SECONDS,
            ),
            "gemini",
            "gemini-2.5-flash",
        )

    # auto fallback chain: Azure OpenAI -> OpenAI -> Gemini
    if azure_key and azure_endpoint:
        api_version = (config.get("AZURE_OPENAI_API_VERSION") or "2024-08-01-preview").strip()
        return (
            AzureOpenAI(
                api_key=azure_key,
                azure_endpoint=azure_endpoint,
                api_version=api_version,
                timeout=_DEFAULT_LLM_TIMEOUT_SECONDS,
            ),
            "azure_openai",
            "gpt-4o-mini",
        )

    if openai_key:
        base_url = (config.get("OPENAI_BASE_URL") or DEFAULT_OPENAI_BASE_URL).strip()
        return (
            OpenAI(
                api_key=openai_key,
                base_url=base_url,
                timeout=_DEFAULT_LLM_TIMEOUT_SECONDS,
            ),
            "openai",
            "gpt-4o-mini",
        )

    if gemini_key:
        base_url = (config.get("GEMINI_BASE_URL") or DEFAULT_GEMINI_BASE_URL).strip()
        return (
            OpenAI(
                api_key=gemini_key,
                base_url=base_url,
                timeout=_DEFAULT_LLM_TIMEOUT_SECONDS,
            ),
            "gemini",
            "gemini-2.5-flash",
        )

    raise RuntimeError("Neither OPENAI_API_KEY nor GEMINI_API_KEY is configured.")


def _is_valid_api_key(value: str | None) -> bool:
    return is_valid_api_key(value)


def _has_llm_key(config: dict[str, str] | None = None) -> bool:
    env = config if config is not None else runtime_config.get_env_snapshot()
    mode = resolve_active_provider(env)
    has_openai = bool(clean_api_key(env.get("OPENAI_API_KEY")))
    has_gemini = bool(clean_api_key(env.get("GEMINI_API_KEY")))
    has_azure = bool(
        clean_api_key(env.get("AZURE_OPENAI_API_KEY"))
        and clean_endpoint_url(env.get("AZURE_OPENAI_ENDPOINT"))
    )
    if mode == "openai":
        return has_openai
    if mode == "gemini":
        return has_gemini
    if mode == "azure_openai":
        return has_azure
    return has_openai or has_gemini or has_azure


def build_ephemeral_async_llm_client(config: dict[str, str]) -> tuple[Any, str, str]:
    from openai import AsyncAzureOpenAI, AsyncOpenAI

    mode = resolve_active_provider(config)
    azure_key = clean_api_key(config.get("AZURE_OPENAI_API_KEY"))
    azure_endpoint = clean_endpoint_url(config.get("AZURE_OPENAI_ENDPOINT"))
    openai_key = clean_api_key(config.get("OPENAI_API_KEY"))
    gemini_key = clean_api_key(config.get("GEMINI_API_KEY"))

    if mode == "azure_openai" or (mode == "auto" and azure_key and azure_endpoint):
        if not (azure_key and azure_endpoint):
            raise RuntimeError("AZURE_OPENAI_API_KEY and AZURE_OPENAI_ENDPOINT are required for azure_openai.")
        api_version = (config.get("AZURE_OPENAI_API_VERSION") or "2024-08-01-preview").strip()
        return (
            AsyncAzureOpenAI(
                api_key=azure_key,
                azure_endpoint=azure_endpoint,
                api_version=api_version,
                timeout=_DEFAULT_LLM_TIMEOUT_SECONDS,
            ),
            "azure_openai",
            "gpt-4o-mini",
        )

    if mode == "openai" or (mode == "auto" and openai_key):
        if not openai_key:
            raise RuntimeError("OPENAI_API_KEY is required for openai.")
        base_url = (config.get("OPENAI_BASE_URL") or DEFAULT_OPENAI_BASE_URL).strip()
        return (
            AsyncOpenAI(
                api_key=openai_key,
                base_url=base_url,
                timeout=_DEFAULT_LLM_TIMEOUT_SECONDS,
            ),
            "openai",
            "gpt-4o-mini",
        )

    if gemini_key:
        base_url = (config.get("GEMINI_BASE_URL") or DEFAULT_GEMINI_BASE_URL).strip()
        return (
            AsyncOpenAI(
                api_key=gemini_key,
                base_url=base_url,
                timeout=_DEFAULT_LLM_TIMEOUT_SECONDS,
            ),
            "gemini",
            "gemini-2.5-flash",
        )

    raise RuntimeError("Neither OPENAI_API_KEY nor GEMINI_API_KEY is configured.")


@lru_cache
def _client() -> Any:
    client, _provider, _default_model = build_ephemeral_llm_client(runtime_config.get_env_snapshot())
    return client


@lru_cache
def _async_client() -> Any:
    client, _provider, _default_model = build_ephemeral_async_llm_client(runtime_config.get_env_snapshot())
    return client


def _raise_llm_http_error(exc: Exception) -> NoReturn:
    detail = runtime_config.sanitize_error_detail(exc)
    if isinstance(exc, RuntimeError):
        raise HTTPException(
            status_code=503,
            detail=f"AI model service not configured: {detail}",
        ) from exc
    if isinstance(exc, RateLimitError):
        raise HTTPException(
            status_code=429,
            detail=f"AI model rate limit exceeded: {detail}",
        ) from exc
    if isinstance(exc, APITimeoutError):
        raise HTTPException(
            status_code=504,
            detail=f"AI model request timed out: {detail}",
        ) from exc
    if isinstance(exc, (APIConnectionError, APIError)):
        raise HTTPException(
            status_code=503,
            detail=f"AI model service temporarily unavailable: {detail}",
        ) from exc
    raise HTTPException(
        status_code=502,
        detail=f"LLM returned malformed or truncated JSON response: {detail}",
    ) from exc


class PathEntry(BaseModel):
    code: str = Field(..., max_length=100)
    name: str = Field(..., max_length=200)
    mastery: float = Field(..., ge=0.0, le=1.0)
    reason: str = Field(..., max_length=500)


class AdvisorReq(BaseModel):
    question: str = Field(..., min_length=1, max_length=1000)
    path: list[PathEntry] = Field(default_factory=list, max_length=50)
    locale: str = Field(default="vi", max_length=10)


@router.post("/llm/advisor")
def llm_advisor(req: AdvisorReq) -> dict[str, str]:
    def retrieve_fn(q: str) -> list[str]:
        if not INDEX.exists():
            return []
        try:
            return rag.retrieve(q, INDEX, embed_fn=rag.gemini_embed, k=3)
        except Exception:
            return []

    try:
        client = _client()
        text = advisor.answer(
            req.question, [p.model_dump() for p in req.path], retrieve_fn, client
        )
    except (
        RuntimeError,
        RateLimitError,
        APITimeoutError,
        APIConnectionError,
        APIError,
        ValueError,
        json.JSONDecodeError,
    ) as exc:
        _raise_llm_http_error(exc)
    return {"answer": text}


class ExerciseReq(BaseModel):
    skill_code: str = Field(..., max_length=100)
    skill_name: str = Field(..., max_length=200)
    cefr: str = Field(..., max_length=10)
    type: str = Field(default="mcq", max_length=50)
    count: int = Field(default=3, ge=1, le=10)


@router.post("/llm/exercises")
def llm_exercises(req: ExerciseReq) -> dict[str, Any]:
    try:
        items = ex_mod.generate(
            _client(),
            req.skill_code,
            req.skill_name,
            req.cefr,
            req.type,
            req.count,
        )
    except (
        RuntimeError,
        RateLimitError,
        APITimeoutError,
        APIConnectionError,
        APIError,
        ValueError,
        json.JSONDecodeError,
    ) as exc:
        _raise_llm_http_error(exc)
    return {
        "exercises": items,
        "model_version": resolve_model_version(),
    }


class AweReq(BaseModel):
    task_prompt: str = Field(..., min_length=1, max_length=2000)
    essay: str = Field(..., min_length=1, max_length=10000)


@router.post("/llm/awe")
def llm_awe(req: AweReq) -> dict[str, Any]:
    try:
        return awe_mod.evaluate(_client(), req.task_prompt, req.essay)
    except (
        RuntimeError,
        RateLimitError,
        APITimeoutError,
        APIConnectionError,
        APIError,
        ValueError,
        json.JSONDecodeError,
    ) as exc:
        _raise_llm_http_error(exc)


class LevelEvaluation(BaseModel):
    status: Literal["EXCEEDS_EXPECTATIONS", "MEETS_EXPECTATIONS", "NEEDS_IMPROVEMENT"]
    summary_vi: str
    encouragement_vi: str


class GrammarChecklistItem(BaseModel):
    grammar_point: str
    status: Literal["MASTERED", "ATTEMPTED_WITH_ERRORS", "NOT_USED"]
    evidence_sentence: str = ""
    feedback_vi: str


class CefrAweFeedbackItem(BaseModel):
    original_sentence: str
    issue_vi: str
    suggestion: str
    explanation_vi: str = ""


class CefrAweResponse(BaseModel):
    level_evaluation: LevelEvaluation
    grammar_checklist: list[GrammarChecklistItem] = Field(default_factory=list)
    improvement_steps: list[str] = Field(default_factory=list)
    feedback: list[CefrAweFeedbackItem] = Field(default_factory=list)
    overall_comment_vi: str = ""


class CefrAweReq(BaseModel):
    task_type: Literal["TASK_1", "TASK_2"] = "TASK_2"
    task_prompt: str = Field(..., min_length=1, max_length=4000)
    essay: str = Field(..., min_length=1, max_length=12000)
    target_cefr: str | None = Field(default=None, max_length=10)
    target_grammars: list[str] = Field(default_factory=list)


def _handle_cefr_awe(req: CefrAweReq) -> dict[str, Any]:
    try:
        return awe_mod.evaluate_cefr(
            _client(),
            task_prompt=req.task_prompt,
            essay=req.essay,
            task_type=req.task_type,
            target_cefr=req.target_cefr,
            target_grammars=req.target_grammars,
        )
    except (
        RuntimeError,
        RateLimitError,
        APITimeoutError,
        APIConnectionError,
        APIError,
        ValueError,
        json.JSONDecodeError,
    ) as exc:
        _raise_llm_http_error(exc)


@router.post("/ml/awe/evaluate-cefr", response_model=CefrAweResponse)
def ml_awe_evaluate_cefr(req: CefrAweReq) -> dict[str, Any]:
    return _handle_cefr_awe(req)


@router.post("/llm/awe/evaluate-cefr", response_model=CefrAweResponse)
def llm_awe_evaluate_cefr(req: CefrAweReq) -> dict[str, Any]:
    return _handle_cefr_awe(req)


class ReadingExplainReq(BaseModel):
    source_kind: Literal["READING", "LISTENING"] = "READING"
    passage: str = Field(..., min_length=1, max_length=6000)
    question_prompt: str = Field(..., min_length=1, max_length=1000)
    question_type: Literal["MULTIPLE_CHOICE", "GAP_FILL", "TRUE_FALSE_NOT_GIVEN"] = "MULTIPLE_CHOICE"
    options: list[str] = Field(..., min_length=2, max_length=6)
    selected_option: str = Field(..., min_length=1, max_length=500)
    correct_option: str = Field(..., min_length=1, max_length=500)
    evidence: str | None = Field(default=None, max_length=1000)
    curriculum_explanation: str = Field(default="", max_length=1500)
    cefr: str | None = Field(default=None, max_length=10)
    locale: str = Field(default="vi", max_length=10)


@router.post("/llm/reading-explain")
def llm_reading_explain(req: ReadingExplainReq) -> dict[str, str]:
    try:
        client = _client()
        text = reading_explain_mod.explain(
            client,
            passage=req.passage,
            question_prompt=req.question_prompt,
            question_type=req.question_type,
            options=req.options,
            selected_option=req.selected_option,
            correct_option=req.correct_option,
            evidence=req.evidence,
            curriculum_explanation=req.curriculum_explanation,
            cefr=req.cefr,
            source_kind=req.source_kind,
        )
    except (
        RuntimeError,
        RateLimitError,
        APITimeoutError,
        APIConnectionError,
        APIError,
        ValueError,
        json.JSONDecodeError,
    ) as exc:
        _raise_llm_http_error(exc)
    return {
        "explanation": text,
        "model_version": resolve_model_version(),
    }


class TutorChatReq(BaseModel):
    message: str = Field(..., min_length=1, max_length=tutor_mod.MAX_MESSAGE_LENGTH)
    quick_action: tutor_mod.TutorQuickAction | None = None
    history: list[tutor_mod.TutorMessageTurn] = Field(
        default_factory=list, max_length=tutor_mod.MAX_HISTORY_TURNS
    )
    context: tutor_mod.TutorUserContext = Field(default_factory=tutor_mod.TutorUserContext)
    word_context: tutor_mod.TutorWordContext | None = None


def _tutor_retrieve_fn(q: str) -> list[str]:
    if not INDEX.exists():
        return []
    try:
        return rag.retrieve(q, INDEX, embed_fn=rag.gemini_embed, k=3)
    except Exception:
        return []


@router.post("/llm/tutor", response_model=tutor_mod.TutorResponse)
def llm_tutor(req: TutorChatReq) -> tutor_mod.TutorResponse:
    if tutor_mod.is_out_of_scope(req.message, quick_action=req.quick_action):
        return tutor_mod.refused_response()

    try:
        client = _client()
        return tutor_mod.respond(
            message=req.message,
            context=req.context,
            retrieve_fn=_tutor_retrieve_fn,
            client=client,
            history=req.history,
            quick_action=req.quick_action,
            word_context=req.word_context,
        )
    except (
        RuntimeError,
        RateLimitError,
        APITimeoutError,
        APIConnectionError,
        APIError,
        ValueError,
        json.JSONDecodeError,
    ) as exc:
        _raise_llm_http_error(exc)


@router.post("/llm/tutor/stream")
async def llm_tutor_stream(req: TutorChatReq) -> StreamingResponse:
    if not tutor_mod.is_out_of_scope(req.message, quick_action=req.quick_action):
        try:
            async_client = _async_client()
        except RuntimeError as exc:
            _raise_llm_http_error(exc)
    else:
        async_client = None

    async def event_stream() -> AsyncIterator[str]:
        try:
            async for item in tutor_mod.respond_stream(
                message=req.message,
                context=req.context,
                retrieve_fn=_tutor_retrieve_fn,
                async_client=async_client,
                history=req.history,
                quick_action=req.quick_action,
                word_context=req.word_context,
            ):
                event_name = item.get("event", "delta")
                payload = (
                    {"delta": item.get("delta", "")}
                    if event_name == "delta"
                    else item.get("response", {})
                )
                yield f"event: {event_name}\ndata: {json.dumps(payload, ensure_ascii=False)}\n\n"
        except Exception as exc:
            detail = runtime_config.sanitize_error_detail(exc)
            err_payload = json.dumps({"error": detail}, ensure_ascii=False)
            yield f"event: error\ndata: {err_payload}\n\n"

    return StreamingResponse(
        event_stream(),
        media_type="text/event-stream",
        headers={
            "Cache-Control": "no-cache, no-transform",
            "Connection": "keep-alive",
            "X-Accel-Buffering": "no",
        },
    )


@router.post("/llm/tutor/weekly-digest", response_model=tutor_mod.WeeklyDigestResult)
def llm_tutor_weekly_digest(req: tutor_mod.WeeklyDigestStats) -> tutor_mod.WeeklyDigestResult:
    try:
        return tutor_mod.generate_weekly_digest(req, _client())
    except (
        RuntimeError,
        RateLimitError,
        APITimeoutError,
        APIConnectionError,
        APIError,
        ValueError,
        json.JSONDecodeError,
    ) as exc:
        _raise_llm_http_error(exc)


class WordLookupReq(BaseModel):
    text: str = Field(..., min_length=1, max_length=word_lookup_mod.MAX_TEXT_LENGTH)
    sentence: str = Field(default="", max_length=word_lookup_mod.MAX_SENTENCE_LENGTH)


@router.post("/llm/lookup", response_model=word_lookup_mod.WordLookupResponse)
def llm_lookup(req: WordLookupReq) -> word_lookup_mod.WordLookupResponse:
    try:
        client = _client()
        return word_lookup_mod.lookup(
            client,
            text=req.text,
            sentence=req.sentence,
        )
    except (
        RuntimeError,
        RateLimitError,
        APITimeoutError,
        APIConnectionError,
        APIError,
        ValueError,
        json.JSONDecodeError,
    ) as exc:
        _raise_llm_http_error(exc)
