"""Compatibility helpers for reasoning models (gpt-5*, o1, o3, o4) and standard LLMs."""

from __future__ import annotations

import re
from typing import Any

REASONING_MODEL_RE = re.compile(r"^(gpt-5|o1|o3|o4)", re.IGNORECASE)

_PLACEHOLDER_EXACT = frozenset(
    {
        "sk-...",
        "aizasy...",
        "your-api-key",
        "your_api_key",
        "your-azure-api-key",
        "your_azure_api_key",
        "your-openai-api-key",
        "your-gemini-api-key",
        "changeme",
        "change-me",
        "change_me",
        "replace-me",
        "replace_me",
    }
)

_PLACEHOLDER_ENDPOINT_MARKERS = (
    "your-resource-name",
    "your-endpoint",
    "changeme",
)


def is_reasoning_model(model: str | None) -> bool:
    """Return True if the model/deployment name belongs to OpenAI/Azure reasoning families."""
    if not model:
        return False
    return bool(REASONING_MODEL_RE.match(model.strip()))


def build_completion_params(
    model: str,
    *,
    max_tokens: int | None = None,
    reasoning_max_tokens: int | None = None,
    temperature: float | None = None,
) -> dict[str, Any]:
    """Build safe token-limit and sampling kwargs for chat.completions.create.

    Reasoning models (gpt-5*, o1, o3, o4) reject `max_tokens` and non-default
    `temperature` values, requiring `max_completion_tokens` instead.
    Standard models keep `max_tokens` and `temperature` unchanged.
    """
    params: dict[str, Any] = {}
    if is_reasoning_model(model):
        limit = reasoning_max_tokens if reasoning_max_tokens is not None else max_tokens
        if limit is not None:
            params["max_completion_tokens"] = limit
        return params

    if max_tokens is not None:
        params["max_tokens"] = max_tokens
    if temperature is not None:
        params["temperature"] = temperature
    return params


def clean_api_key(value: str | None) -> str | None:
    """Return stripped API key if valid, or None if empty or a sample placeholder."""
    if value is None:
        return None
    cleaned = value.strip()
    if not cleaned:
        return None
    lower = cleaned.lower()
    if lower in _PLACEHOLDER_EXACT or lower.endswith("..."):
        return None
    if lower.startswith(("your-", "your_", "<your")):
        return None
    return cleaned


def is_valid_api_key(value: str | None) -> bool:
    """Return True when the API key is non-empty and not a sample placeholder."""
    return clean_api_key(value) is not None


def clean_endpoint_url(value: str | None) -> str | None:
    """Return stripped endpoint URL if valid, or None if empty or a sample placeholder."""
    if value is None:
        return None
    cleaned = value.strip()
    if not cleaned:
        return None
    lower = cleaned.lower()
    if lower.endswith("...") or any(marker in lower for marker in _PLACEHOLDER_ENDPOINT_MARKERS):
        return None
    return cleaned
