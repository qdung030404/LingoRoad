"""AI Learning Tutor service with 4-layer guardrails, RAG, SSE streaming, and structured output."""

from __future__ import annotations

from collections.abc import AsyncIterator, Callable
import json
import os
import re
from typing import Any, Literal

from lingoroad_ml.llm.model_compat import build_completion_params
from lingoroad_ml.llm.tutor_guardrails import (
    SYSTEM_TUTOR,
    _PERSONA_HIJACK_RE,
    _REFUSED_MESSAGE,
    _SAFE_ENGLISH_ROLEPLAY_RE,
    _STRICT_BLOCK_PATTERNS,
    _VALID_INTENTS,
    _clean_quiz_list,
    _clean_vocab_item,
    _normalize_payload,
    _normalize_quiz_dict,
    _normalize_vocab_dict,
    _pick_str,
    _pick_str_list,
    _strip_json_fences,
    is_out_of_scope,
    parse_tutor_response,
    refused_response,
)
from lingoroad_ml.llm.tutor_models import (
    MAX_HISTORY_TURNS,
    MAX_MESSAGE_LENGTH,
    MAX_OUTPUT_TOKENS,
    MAX_QUIZ_OUTPUT_TOKENS,
    MAX_RICH_CARD_OUTPUT_TOKENS,
    REASONING_MAX_OUTPUT_TOKENS,
    REASONING_MAX_QUIZ_OUTPUT_TOKENS,
    RICH_TOKEN_ACTIONS,
    TutorClozeStoryCard,
    TutorDeckDraftCard,
    TutorDueVocab,
    TutorHardVocabItem,
    TutorIntent,
    TutorLessonCard,
    TutorMessageTurn,
    TutorMiniQuiz,
    TutorMistakeItem,
    TutorPracticePromptCard,
    TutorPracticeSkill,
    TutorQuickAction,
    TutorRecommendedLesson,
    TutorResponse,
    TutorRoleplayCard,
    TutorScheduleActionCard,
    TutorScheduleSnapshot,
    TutorStatus,
    TutorTranslationCard,
    TutorUserContext,
    TutorVocabCard,
    TutorWordContext,
    TutorYesterdayLesson,
    VALID_PREFERRED_KINDS,
    WeeklyDigestResult,
    WeeklyDigestStats,
    _REMINDER_TIME_RE,
)

__all__ = [
    "MAX_HISTORY_TURNS",
    "MAX_MESSAGE_LENGTH",
    "MAX_OUTPUT_TOKENS",
    "MAX_QUIZ_OUTPUT_TOKENS",
    "MAX_RICH_CARD_OUTPUT_TOKENS",
    "REASONING_MAX_OUTPUT_TOKENS",
    "REASONING_MAX_QUIZ_OUTPUT_TOKENS",
    "RICH_TOKEN_ACTIONS",
    "SYSTEM_TUTOR",
    "TutorClozeStoryCard",
    "TutorDeckDraftCard",
    "TutorDueVocab",
    "TutorHardVocabItem",
    "TutorIntent",
    "TutorLessonCard",
    "TutorMessageTurn",
    "TutorMiniQuiz",
    "TutorMistakeItem",
    "TutorPracticePromptCard",
    "TutorPracticeSkill",
    "TutorQuickAction",
    "TutorRecommendedLesson",
    "TutorResponse",
    "TutorRoleplayCard",
    "TutorScheduleActionCard",
    "TutorScheduleSnapshot",
    "TutorStatus",
    "TutorTranslationCard",
    "TutorUserContext",
    "TutorVocabCard",
    "TutorWordContext",
    "TutorYesterdayLesson",
    "VALID_PREFERRED_KINDS",
    "WeeklyDigestResult",
    "WeeklyDigestStats",
    "build_tutor_messages",
    "generate_weekly_digest",
    "is_out_of_scope",
    "parse_tutor_response",
    "refused_response",
    "respond",
    "respond_stream",
]


def build_tutor_messages(
    message: str,
    context: TutorUserContext,
    rag_chunks: list[str],
    history: list[TutorMessageTurn],
    quick_action: str | None = None,
    word_context: TutorWordContext | None = None,
) -> list[dict[str, str]]:
    ctx_payload = context.model_dump()
    rag_text = "\n---\n".join(rag_chunks[:3]) if rag_chunks else "(Không có trích đoạn giáo trình bổ sung)"
    action_hint = f"\nHành động nhanh được chọn: {quick_action}" if quick_action else ""

    messages: list[dict[str, str]] = [
        {"role": "system", "content": SYSTEM_TUTOR},
        {
            "role": "system",
            "content": (
                f"NGỮ CẢNH HỌC VIÊN (JSON):\n{json.dumps(ctx_payload, ensure_ascii=False)}\n\n"
                f"TÀI LIỆU GIÁO TRÌNH THAM KHẢO:\n{rag_text}"
            ),
        },
    ]

    if word_context is not None:
        context_lines = [
            "NGỮ CẢNH TRA TỪ TẠI CHỖ:",
            f"- Từ/cụm đang chọn: {word_context.selected_text.strip()}",
        ]
        if (word_context.sentence or "").strip():
            context_lines.append(f"- Câu chứa từ: {(word_context.sentence or '').strip()}")
        if (word_context.surface_kind or "").strip():
            context_lines.append(f"- Bề mặt bài học: {(word_context.surface_kind or '').strip()}")
        if (word_context.cefr or "").strip():
            context_lines.append(f"- Trình độ bài: {(word_context.cefr or '').strip()}")
        context_lines.extend([
            "YÊU CẦU KHI CÓ NGỮ CẢNH TRA TỪ TẠI CHỖ:",
            "- Giải thích nghĩa tiếng Việt chính xác theo ngữ cảnh câu chứa từ ở trên.",
            "- Nếu từ đang chọn là biến thể (số nhiều, chia thì, phân từ...) hoặc nằm trong phrasal verb / idiom / collocation ở câu đó, hãy nhận diện đúng cụm/dạng gốc và chuẩn hóa `vocab_card.word` về dạng gốc hoặc cụm chuẩn.",
            "- Trả về `vocab_card` súc tích khi phù hợp, và BẮT BUỘC đặt null/rỗng tất cả các card khác.",
        ])
        messages.append({"role": "system", "content": "\n".join(context_lines)})

    for turn in history[-MAX_HISTORY_TURNS:]:
        content = turn.content.strip()
        if not content:
            continue
        limit = 1500 if turn.role == "assistant" else MAX_MESSAGE_LENGTH
        messages.append({"role": turn.role, "content": content[:limit]})

    messages.append({"role": "user", "content": f"{message.strip()}{action_hint}"})
    return messages


class _ReplyViStreamExtractor:
    """Incremental JSON string extractor for `reply_vi` across arbitrary token chunks."""

    _KEY_PATTERN = re.compile(r'"reply_vi"\s*:\s*"')
    _ESCAPE_MAP = {
        '"': '"',
        "\\": "\\",
        "/": "/",
        "b": "\b",
        "f": "\f",
        "n": "\n",
        "r": "",
        "t": "\t",
    }

    def __init__(self) -> None:
        self._buf = ""
        self._pos = 0
        self._state: Literal["SEARCH", "VALUE", "DONE"] = "SEARCH"

    def feed(self, chunk: str) -> str:
        if not chunk or self._state == "DONE":
            return ""
        self._buf += chunk
        if self._state == "SEARCH":
            match = self._KEY_PATTERN.search(self._buf)
            if not match:
                return ""
            self._pos = match.end()
            self._state = "VALUE"

        out: list[str] = []
        n = len(self._buf)
        while self._pos < n:
            ch = self._buf[self._pos]
            if ch == '"':
                self._pos += 1
                self._state = "DONE"
                break
            if ch != "\\":
                out.append(ch)
                self._pos += 1
                continue
            if self._pos + 1 >= n:
                break
            esc = self._buf[self._pos + 1]
            if esc in self._ESCAPE_MAP:
                out.append(self._ESCAPE_MAP[esc])
                self._pos += 2
                continue
            if esc == "u":
                if self._pos + 6 > n:
                    break
                hex4 = self._buf[self._pos + 2 : self._pos + 6]
                try:
                    code = int(hex4, 16)
                except ValueError:
                    self._pos += 6
                    continue
                if 0xD800 <= code <= 0xDBFF:
                    if self._pos + 12 > n:
                        break
                    pair_raw = self._buf[self._pos : self._pos + 12]
                    try:
                        out.append(json.loads(f'"{pair_raw}"'))
                        self._pos += 12
                        continue
                    except ValueError:
                        pass
                out.append(chr(code))
                self._pos += 6
                continue
            out.append(esc)
            self._pos += 2
        return "".join(out)


def _prepare_completion_call(
    message: str,
    context: TutorUserContext,
    retrieve_fn: Callable[[str], list[str]] | None,
    history: list[TutorMessageTurn] | None,
    quick_action: str | None,
    word_context: TutorWordContext | None,
) -> tuple[str, list[dict[str, str]], dict[str, Any]]:
    skip_rag = word_context is not None and quick_action == "VOCAB_EXPLAIN"
    chunks = [] if skip_rag else (retrieve_fn(message) if retrieve_fn else [])
    model = (
        os.environ.get("AZURE_OPENAI_DEPLOYMENT_NAME")
        or os.environ.get("LINGOROAD_LLM_MODEL_VERSION", "gemini-2.5-flash")
    )
    msgs = build_tutor_messages(
        message=message,
        context=context,
        rag_chunks=chunks,
        history=history or [],
        quick_action=quick_action,
        word_context=word_context,
    )
    is_rich = quick_action in RICH_TOKEN_ACTIONS
    max_tokens = MAX_RICH_CARD_OUTPUT_TOKENS if is_rich else MAX_OUTPUT_TOKENS
    reasoning_max_tokens = (
        REASONING_MAX_QUIZ_OUTPUT_TOKENS if is_rich else REASONING_MAX_OUTPUT_TOKENS
    )
    completion_params = build_completion_params(
        model,
        max_tokens=max_tokens,
        reasoning_max_tokens=reasoning_max_tokens,
        temperature=0.4,
    )
    return model, msgs, completion_params


def respond(
    message: str,
    context: TutorUserContext,
    retrieve_fn: Callable[[str], list[str]] | None,
    client: Any,
    history: list[TutorMessageTurn] | None = None,
    quick_action: str | None = None,
    word_context: TutorWordContext | None = None,
) -> TutorResponse:
    if is_out_of_scope(message, quick_action=quick_action):
        return refused_response()

    model, msgs, completion_params = _prepare_completion_call(
        message=message,
        context=context,
        retrieve_fn=retrieve_fn,
        history=history,
        quick_action=quick_action,
        word_context=word_context,
    )
    resp = client.chat.completions.create(
        model=model,
        response_format={"type": "json_object"},
        messages=msgs,
        **completion_params,
    )
    raw_content = resp.choices[0].message.content or ""
    return parse_tutor_response(raw_content, context, word_context=word_context)


async def respond_stream(
    message: str,
    context: TutorUserContext,
    retrieve_fn: Callable[[str], list[str]] | None,
    async_client: Any,
    history: list[TutorMessageTurn] | None = None,
    quick_action: str | None = None,
    word_context: TutorWordContext | None = None,
) -> AsyncIterator[dict[str, Any]]:
    if is_out_of_scope(message, quick_action=quick_action):
        refused = refused_response()
        yield {"event": "delta", "delta": refused.reply_vi}
        yield {"event": "final", "response": refused.model_dump()}
        return

    model, msgs, completion_params = _prepare_completion_call(
        message=message,
        context=context,
        retrieve_fn=retrieve_fn,
        history=history,
        quick_action=quick_action,
        word_context=word_context,
    )
    stream = await async_client.chat.completions.create(
        model=model,
        response_format={"type": "json_object"},
        messages=msgs,
        stream=True,
        **completion_params,
    )
    extractor = _ReplyViStreamExtractor()
    raw_parts: list[str] = []
    async for chunk in stream:
        choices = getattr(chunk, "choices", None)
        if not choices:
            continue
        delta_obj = getattr(choices[0], "delta", None)
        piece = getattr(delta_obj, "content", None)
        if not piece:
            continue
        raw_parts.append(piece)
        text_delta = extractor.feed(piece)
        if text_delta:
            yield {"event": "delta", "delta": text_delta}

    parsed = parse_tutor_response("".join(raw_parts), context, word_context=word_context)
    yield {"event": "final", "response": parsed.model_dump()}


def generate_weekly_digest(
    stats: WeeklyDigestStats,
    client: Any,
) -> WeeklyDigestResult:
    model = (
        os.environ.get("AZURE_OPENAI_DEPLOYMENT_NAME")
        or os.environ.get("LINGOROAD_LLM_MODEL_VERSION", "gemini-2.5-flash")
    )
    completion_params = build_completion_params(
        model,
        max_tokens=320,
        reasoning_max_tokens=1000,
        temperature=0.4,
    )
    prompt = (
        "Tạo báo cáo tổng kết tuần học tiếng Anh LingoRoad thật ngắn gọn, ấm áp bằng tiếng Việt. "
        f"Dữ liệu 7 ngày qua: trình độ hiện tại {stats.current_cefr} (mục tiêu {stats.target_cefr}), "
        f"tổng thời gian {stats.total_minutes} phút, hoàn thành {stats.completed_lessons} bài học, "
        f"đã nhớ {stats.remembered_words} từ vựng, kỹ năng cần cải thiện: {', '.join(stats.weak_skills) or 'đồng đều'}. "
        'Trả về JSON: {"summary_vi": "2 câu nhận xét tiến độ tuần qua (<= 65 từ)", '
        '"focus_next_week_vi": "1 câu gợi ý trọng tâm tuần tới (<= 35 từ)"}'
    )
    resp = client.chat.completions.create(
        model=model,
        response_format={"type": "json_object"},
        messages=[
            {"role": "system", "content": "Bạn là Trợ lý Học tập LingoRoad. Luôn trả về JSON hợp lệ."},
            {"role": "user", "content": prompt},
        ],
        **completion_params,
    )
    raw = _strip_json_fences(resp.choices[0].message.content or "{}")
    data = json.loads(raw)
    summary = str(data.get("summary_vi") or "").strip()[:400]
    focus = str(data.get("focus_next_week_vi") or "").strip()[:260]
    if not summary:
        raise ValueError("Empty weekly digest summary")
    return WeeklyDigestResult(
        summary_vi=summary,
        focus_next_week_vi=focus or f"Tiếp tục duy trì đều đặn lộ trình {stats.current_cefr} mỗi ngày nhé!",
    )
