import asyncio
import io
import os
from functools import lru_cache
from xml.sax.saxutils import escape
import httpx
from fastapi import APIRouter, UploadFile, Form, HTTPException, Request
from python_multipart.multipart import MultipartParser, parse_options_header
from lingoroad_ml.llm.model_compat import build_completion_params
from lingoroad_ml.speech.scoring import word_scores, fluency_from_wpm
from lingoroad_ml.speech import azure

router = APIRouter()
MAX_AUDIO_BYTES = 10 * 1024 * 1024
MAX_DURATION_SECONDS = 120
MODEL_VERSION = os.environ.get("LINGOROAD_SPEECH_MODEL_VERSION", "faster-whisper-small")
_speech_slots = asyncio.Semaphore(max(
    1, int(os.environ.get("LINGOROAD_SPEECH_CONCURRENCY", "1"))))
_azure_speech_slots = asyncio.Semaphore(max(
    1, int(os.environ.get("LINGOROAD_AZURE_SPEECH_CONCURRENCY", "8"))))
_tts_client: httpx.AsyncClient | None = None


def _get_tts_client() -> httpx.AsyncClient:
    global _tts_client
    if _tts_client is None or _tts_client.is_closed:
        _tts_client = httpx.AsyncClient(timeout=10, follow_redirects=False)
    return _tts_client


async def close_tts_client() -> None:
    global _tts_client
    if _tts_client is not None and not _tts_client.is_closed:
        await _tts_client.aclose()
    _tts_client = None


@router.post("/speech/topic/score")
@router.post("/speech/read-aloud/score")
async def read_aloud_score(request: Request):
    profile = request.headers.get("x-speaking-profile", "read-aloud-v1")
    azure.assessment_parameters("", profile)
    # Do not use UploadFile here: Starlette may spool malicious uploads to disk
    # before route-level size validation runs. Parse a bounded body in memory.
    media_type, options = parse_options_header(request.headers.get("content-type", ""))
    boundary = options.get(b"boundary")
    if media_type != b"multipart/form-data" or not boundary or len(boundary) > 200:
        raise HTTPException(415, "invalid_multipart")
    fields, current = {}, {}
    finished = False

    def part_begin():
        current.clear()
        current.update(header=bytearray(), value=bytearray(), headers={}, data=bytearray())

    def header_field(data, start, end):
        current["header"].extend(data[start:end])
        if len(current["header"]) > 1024:
            raise HTTPException(413, "multipart_headers_too_large")

    def header_value(data, start, end):
        current["value"].extend(data[start:end])
        if len(current["value"]) > 4096:
            raise HTTPException(413, "multipart_headers_too_large")

    def header_end():
        current["headers"][bytes(current["header"]).lower()] = bytes(current["value"])
        current["header"].clear()
        current["value"].clear()

    def headers_finished():
        _, opts = parse_options_header(current["headers"].get(b"content-disposition", b""))
        name = opts.get(b"name")
        if name not in {b"file", b"prompt_text"} or name in fields:
            raise HTTPException(422, "invalid_multipart_fields")
        current["name"] = name

    def part_data(data, start, end):
        limit = azure.MAX_BYTES if current["name"] == b"file" else 4000
        if len(current["data"]) + end - start > limit:
            raise HTTPException(413, "audio_too_large")
        current["data"].extend(data[start:end])

    def part_end():
        fields[current["name"]] = bytes(current["data"])

    def end():
        nonlocal finished
        finished = True

    callbacks = {"on_part_begin": part_begin, "on_header_field": header_field,
        "on_header_value": header_value, "on_header_end": header_end,
        "on_headers_finished": headers_finished, "on_part_data": part_data,
        "on_part_end": part_end, "on_end": end}
    parser = MultipartParser(boundary, callbacks)
    received = 0
    try:
        async for chunk in request.stream():
            received += len(chunk)
            if received > azure.MAX_BYTES + 16384:
                raise HTTPException(413, "audio_too_large")
            parser.write(chunk)
        parser.finalize()
        if not finished or set(fields) != {b"file", b"prompt_text"}:
            raise HTTPException(422, "invalid_multipart_fields")
        prompt = fields[b"prompt_text"].decode("utf-8")
    except (ValueError, KeyError, UnicodeError):
        raise HTTPException(422, "invalid_multipart") from None
    if request.url.path.endswith("/topic/score"):
        from lingoroad_ml.speech import topic
        async with _azure_speech_slots:
            try:
                return await asyncio.wait_for(asyncio.to_thread(topic.assess, fields[b"file"]), timeout=85)
            except TimeoutError:
                raise HTTPException(504, "azure_timeout") from None
    return await azure.assess(fields[b"file"], prompt, profile)

def _valid_signature(content_type: str | None, data: bytes) -> bool:
    signatures = {
        "audio/webm": data.startswith(b"\x1a\x45\xdf\xa3"),
        "audio/ogg": data.startswith(b"OggS"),
        "audio/wav": data.startswith(b"RIFF") and data[8:12] == b"WAVE",
        "audio/x-wav": data.startswith(b"RIFF") and data[8:12] == b"WAVE",
        "audio/mpeg": data.startswith(b"ID3") or (
            len(data) >= 2 and data[0] == 0xFF and data[1] & 0xE0 == 0xE0),
        "audio/mp4": len(data) >= 12 and data[4:8] == b"ftyp",
        "audio/x-m4a": len(data) >= 12 and data[4:8] == b"ftyp",
    }
    return signatures.get((content_type or "").split(";", 1)[0].lower(), False)

FEEDBACK_PROMPT = """Học viên đọc câu: "{expected}"
Whisper nghe được: "{transcript}". Các từ bị thiếu/sai: {missing}.
Viết 2-3 câu phản hồi tiếng Việt: khen điểm tốt, chỉ ra từ cần luyện,
gợi ý cách phát âm (chú ý lỗi phổ biến của người Việt như /th/, âm cuối)."""

@lru_cache
def _whisper():
    """Local faster-whisper. "small" fits easily in the 4060's 8 GB; CPU fallback for dev boxes."""
    from faster_whisper import WhisperModel
    try:
        return WhisperModel("small", device="cuda", compute_type="float16")
    except Exception:
        return WhisperModel("small", device="cpu", compute_type="int8")

@router.post("/speech/score")
async def speech_score(file: UploadFile, prompt_text: str = Form(...)):
    data = await file.read(MAX_AUDIO_BYTES + 1)
    if len(data) > MAX_AUDIO_BYTES:
        raise HTTPException(status_code=413, detail="audio_too_large")
    if not _valid_signature(file.content_type, data):
        raise HTTPException(status_code=415, detail="unsupported_audio_type")
    async with _speech_slots:
        return await asyncio.to_thread(_score_sync, data, prompt_text)


def _score_sync(data: bytes, prompt_text: str):
    from lingoroad_ml.serving.llm_routes import _client
    audio = io.BytesIO(data)
    segments, info = _whisper().transcribe(audio, language="en")
    duration = max(info.duration or 0.0, 0.1)
    if duration > MAX_DURATION_SECONDS:
        raise HTTPException(status_code=413, detail="audio_too_long")
    transcript = " ".join(seg.text.strip() for seg in segments)

    s = word_scores(prompt_text, transcript)
    wpm = len(transcript.split()) / (duration / 60.0)
    fluency = fluency_from_wpm(wpm)
    total = round(0.6 * s["accuracy"] + 0.2 * s["completeness"] + 0.2 * fluency, 3)

    try:
        model = (
            os.environ.get("AZURE_OPENAI_DEPLOYMENT_NAME")
            or os.environ.get("LINGOROAD_LLM_MODEL_VERSION", "gemini-3.8-flash")
        )
        fb = _client().chat.completions.create(
            model=model,
            **build_completion_params(model, temperature=0.4),
            messages=[
                {
                    "role": "user",
                    "content": FEEDBACK_PROMPT.format(
                        expected=prompt_text,
                        transcript=transcript,
                        missing=", ".join(s["missing_words"]) or "không có",
                    ),
                }
            ],
        )
        feedback = fb.choices[0].message.content
    except Exception:
        feedback = "Phản hồi chi tiết tạm thời không khả dụng."
    return {"transcript": transcript, "accuracy": s["accuracy"],
            "completeness": s["completeness"], "fluency": fluency,
            "total": total, "duration_seconds": duration,
            "model_version": MODEL_VERSION, "feedback_vi": feedback}


from pydantic import BaseModel, Field

class TopicContentRequest(BaseModel):
    topic: str = Field(min_length=1, max_length=1000)
    hints: list[str] = Field(default_factory=list, max_length=3)
    transcript: str = Field(min_length=1, max_length=12000)
    durationSeconds: float = Field(gt=0, le=60, allow_inf_nan=False)
    visualContext: str | None = Field(default=None, max_length=2000)

@router.post("/speech/topic/content")
async def topic_content(req: TopicContentRequest):
    from lingoroad_ml.speech.content import evaluate
    return await asyncio.to_thread(
        evaluate,
        req.topic,
        req.hints,
        req.transcript,
        req.durationSeconds,
        visual_context=req.visualContext,
    )


class ConversationTranslationRequest(BaseModel):
    text: str = Field(min_length=1, max_length=12000)


class ConversationTurn(BaseModel):
    itemId: str | None = Field(default=None, min_length=1, max_length=200)
    role: str = Field(pattern="^(USER|ASSISTANT)$")
    transcript: str = Field(min_length=0, max_length=12000)


class RoleplayTaskSpec(BaseModel):
    id: str = Field(min_length=1, max_length=100)
    titleVi: str = Field(default="", max_length=300)
    titleEn: str = Field(default="", max_length=300)
    criteriaEn: str = Field(min_length=1, max_length=500)


class RoleplayContextSpec(BaseModel):
    situationVi: str = Field(default="", max_length=1500)
    aiPersona: str = Field(default="", max_length=1000)
    learnerRole: str = Field(default="", max_length=500)
    tasks: list[RoleplayTaskSpec] = Field(default_factory=list, max_length=6)


class ConversationAssessmentRequest(BaseModel):
    perTurn: bool = False
    topic: str = Field(min_length=1, max_length=1000)
    turns: list[ConversationTurn] = Field(max_length=256)
    roleplay: RoleplayContextSpec | None = None


class RoleplayTaskCheckRequest(BaseModel):
    situation: str = Field(min_length=1, max_length=1500)
    tasks: list[RoleplayTaskSpec] = Field(min_length=1, max_length=6)
    turns: list[ConversationTurn] = Field(max_length=256)


class CustomRoleplayGenerateRequest(BaseModel):
    prompt: str = Field(min_length=3, max_length=600)
    learnerRole: str = Field(default="", max_length=200)
    aiRole: str = Field(default="", max_length=200)
    cefrLevel: str = Field(default="B1", pattern="^(A1|A2|B1|B2|C1|C2)$")


@router.post("/speech/roleplay/generate")
async def roleplay_generate(req: CustomRoleplayGenerateRequest):
    from lingoroad_ml.speech.content import generate_custom_roleplay
    if not req.prompt.strip():
        raise HTTPException(422, "empty_roleplay_prompt")
    try:
        return await asyncio.to_thread(
            generate_custom_roleplay,
            req.prompt,
            learner_role=req.learnerRole,
            ai_role=req.aiRole,
            cefr_level=req.cefrLevel,
        )
    except RuntimeError:
        raise HTTPException(503, "roleplay_generator_unavailable") from None
    except Exception:
        raise HTTPException(502, "roleplay_generation_failed") from None


@router.post("/speech/roleplay/check-tasks")
async def roleplay_check_tasks(req: RoleplayTaskCheckRequest):
    from lingoroad_ml.speech.content import check_roleplay_tasks
    if sum(len(turn.transcript) for turn in req.turns) > 48000:
        raise HTTPException(413, "conversation_too_large")
    turns = [turn.model_dump(exclude_none=True) for turn in req.turns if turn.transcript.strip()]
    tasks = [task.model_dump() for task in req.tasks]
    return await asyncio.to_thread(check_roleplay_tasks, req.situation, tasks, turns)


@router.post("/speech/conversation/content")
async def conversation_content(req: ConversationAssessmentRequest):
    from lingoroad_ml.speech.content import evaluate
    transcript = "\n".join(turn.transcript for turn in req.turns if turn.role == "USER")
    if sum(len(turn.transcript) for turn in req.turns) > 48000:
        raise HTTPException(413, "conversation_too_large")
    turns = [turn.model_dump(exclude_none=True) for turn in req.turns if turn.transcript.strip()]
    extra = {"roleplay": req.roleplay.model_dump()} if req.roleplay is not None else {}
    result = await asyncio.to_thread(evaluate, req.topic, [], transcript, None, conversation=turns, **extra)
    return {**result, "assessmentScope": "whole_conversation"}


class ConversationSampleRequest(BaseModel):
    text: str = Field(min_length=1, max_length=300)


@router.post("/speech/conversation/sample")
async def conversation_sample(req: ConversationSampleRequest):
    from fastapi.responses import Response

    text = req.text.strip()
    if not text:
        raise HTTPException(422, "sample_empty")
    key, region = azure.configuration()
    ssml = (
        '<speak version="1.0" xmlns="http://www.w3.org/2001/10/synthesis" xml:lang="en-US">'
        f'<voice name="en-US-JennyNeural">{escape(text)}</voice></speak>'
    )
    try:
        client = _get_tts_client()
        result = await client.post(
            f"https://{region}.tts.speech.microsoft.com/cognitiveservices/v1",
            headers={
                "Ocp-Apim-Subscription-Key": key,
                "Content-Type": "application/ssml+xml",
                "X-Microsoft-OutputFormat": "audio-16khz-32kbitrate-mono-mp3",
                "User-Agent": "LingoRoad",
            },
            content=ssml.encode("utf-8"),
        )
        result.raise_for_status()
    except httpx.HTTPError:
        raise HTTPException(503, "sample_unavailable") from None
    if not result.content or len(result.content) > 256 * 1024:
        raise HTTPException(502, "sample_invalid_response")
    return Response(content=result.content, media_type="audio/mpeg")


@router.post("/speech/conversation/score")
async def conversation_pronunciation(request: Request):
    from lingoroad_ml.speech import topic
    data = bytearray()
    async for chunk in request.stream():
        if len(data) + len(chunk) > 6 * 1024 * 1024:
            raise HTTPException(413, "audio_too_large")
        data.extend(chunk)
    async with _azure_speech_slots:
        try:
            result = await asyncio.wait_for(asyncio.to_thread(
                topic.assess, bytes(data), max_seconds=180, max_bytes=6 * 1024 * 1024,
                timeout_seconds=195), timeout=200)
        except TimeoutError:
            raise HTTPException(504, "azure_timeout") from None
    return {**result, "assessmentProfile": "conversation-speaking-v1",
            "adapterVersion": "azure-conversation-v1-ipa"}


@router.post("/speech/conversation/translate")
async def translate_conversation(req: ConversationTranslationRequest):
    from lingoroad_ml.speech.translation import translate
    return await asyncio.to_thread(translate, req.text)
