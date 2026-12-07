import asyncio
import hmac
import importlib.util
import os
from collections.abc import AsyncIterator, Awaitable, Callable
from contextlib import asynccontextmanager
from pathlib import Path
from dotenv import load_dotenv

load_dotenv()

from fastapi import FastAPI, Request, Response
from fastapi.responses import JSONResponse
from pydantic import BaseModel, Field

from lingoroad_ml.cat import select_next
from lingoroad_ml.irt import eap_estimate
from lingoroad_ml.serving import ai_config_routes, kt_routes, llm_routes, runtime_config, speech_routes
from lingoroad_ml.speech import azure


def _required_models() -> set[str]:
    raw = os.environ.get("LINGOROAD_ML_REQUIRED_MODELS", "cat")
    return {value.strip().lower() for value in raw.split(",") if value.strip()}


def _llm_configured(snapshot: dict[str, str] | None = None) -> bool:
    env = snapshot if snapshot is not None else runtime_config.get_env_snapshot()
    mode = llm_routes.resolve_active_provider(env)
    has_openai = bool(env.get("OPENAI_API_KEY", "").strip())
    has_gemini = bool(env.get("GEMINI_API_KEY", "").strip())
    has_azure = bool(
        env.get("AZURE_OPENAI_API_KEY", "").strip()
        and env.get("AZURE_OPENAI_ENDPOINT", "").strip()
    )
    if mode == "openai":
        return has_openai
    if mode == "gemini":
        return has_gemini
    if mode == "azure_openai":
        return has_azure
    return has_openai or has_gemini or has_azure


def _production_config_is_valid() -> None:
    environment = os.environ.get("LINGOROAD_ENVIRONMENT", "development").lower()
    token = runtime_config.get_internal_token()
    if environment == "production" and len(token) < 32:
        raise RuntimeError(
            "LINGOROAD_ML_INTERNAL_TOKEN must contain at least 32 characters"
        )


_production_config_is_valid()


@asynccontextmanager
async def lifespan(_: FastAPI) -> AsyncIterator[None]:
    await runtime_config.pull_from_backend_on_startup()
    if os.environ.get("LINGOROAD_ML_PREWARM", "false").lower() == "true":
        required = _required_models()
        if "speech" in required:
            await asyncio.to_thread(speech_routes._whisper)
        if "llm" in required:
            await asyncio.to_thread(llm_routes._client)
        if "kt" in required:
            await asyncio.to_thread(kt_routes._load)
    try:
        yield
    finally:
        await speech_routes.close_tts_client()


app = FastAPI(title="LingoRoad ML Service", lifespan=lifespan)
app.include_router(kt_routes.router)
app.include_router(llm_routes.router)
app.include_router(speech_routes.router)
app.include_router(ai_config_routes.router)


@app.middleware("http")
async def require_internal_token(
    request: Request,
    call_next: Callable[[Request], Awaitable[Response]],
) -> Response:
    if request.url.path in {"/health", "/ready"}:
        return await call_next(request)

    expected = runtime_config.get_internal_token()
    is_internal_route = request.url.path.startswith("/internal/")
    if is_internal_route and not expected:
        return JSONResponse(
            {"error": "invalid_internal_token"}, status_code=401
        )

    if expected:
        provided = request.headers.get("x-internal-token", "")
        if not hmac.compare_digest(provided, expected):
            return JSONResponse(
                {"error": "invalid_internal_token"}, status_code=401
            )
    return await call_next(request)


class HistoryEntry(BaseModel):
    a: float = Field(..., gt=0.0)
    b: float
    c: float = Field(..., ge=0.0, lt=1.0)
    correct: bool


class Candidate(BaseModel):
    item_id: str
    a: float = Field(..., gt=0.0)
    b: float
    c: float = Field(..., ge=0.0, lt=1.0)


class CatSelectRequest(BaseModel):
    history: list[HistoryEntry]
    candidates: list[Candidate]


class CatSelectResponse(BaseModel):
    theta: float
    se: float
    next_item_id: str | None


@app.get("/health")
def health() -> dict[str, str]:
    return {"status": "ok"}


@app.get("/ready")
def ready() -> JSONResponse:
    snapshot = runtime_config.get_env_snapshot()
    rag_index = Path(snapshot.get("QG_RAG_INDEX", "data/corpus_index.npz"))
    default_kt_checkpoint = (
        Path(__file__).resolve().parents[2] / "checkpoints" / "saint_plus.pt"
    )
    kt_checkpoint = Path(
        snapshot.get("QG_KT_CHECKPOINT") or str(default_kt_checkpoint)
    )
    try:
        topic_sdk = importlib.util.find_spec("azure.cognitiveservices.speech") is not None
    except ModuleNotFoundError:
        topic_sdk = False
    llm_ready = _llm_configured(snapshot)
    components = {
        "cat": "ready",
        "llm": "ready" if llm_ready else "missing_config",
        "rag": "ready" if rag_index.exists() else "missing_artifact",
        "speech": (
            "ready"
            if speech_routes._whisper.cache_info().currsize > 0
            else "cold"
        ),
        "speech_azure": azure.readiness(),
        "speech_topic": "ready" if topic_sdk and azure.readiness() == "ready" else "missing_config",
        "speaking_content": "ready" if snapshot.get("SPEAKING_CONTENT_MODEL", "").strip() and llm_ready else "missing_config",
        "kt": "ready" if kt_checkpoint.exists() else "missing_artifact",
    }
    acceptable = {"ready", "cold"}
    required = _required_models()
    is_ready = all(components.get(name) in acceptable for name in required)
    return JSONResponse(
        {"status": "ready" if is_ready else "not_ready", "components": components,
         "speakingProfiles": sorted(azure.PROFILES | ({"topic-speaking-v1"} if topic_sdk else set()))},
        status_code=200 if is_ready else 503,
    )


@app.post("/cat/select", response_model=CatSelectResponse)
def cat_select(req: CatSelectRequest) -> CatSelectResponse:
    theta, se = eap_estimate(
        [(h.a, h.b, h.c, h.correct) for h in req.history]
    )
    next_id = select_next(
        theta, [(c.item_id, c.a, c.b, c.c) for c in req.candidates]
    )
    return CatSelectResponse(theta=theta, se=se, next_item_id=next_id)
