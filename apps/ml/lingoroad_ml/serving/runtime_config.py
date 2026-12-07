"""Runtime AI configuration overlay and startup pull from LingoRoad Backend."""
from __future__ import annotations

import asyncio
import ipaddress
import logging
import os
import re
import threading
from typing import Any
from urllib.parse import urlparse

import httpx

from lingoroad_ml.llm.model_compat import clean_api_key, clean_endpoint_url

logger = logging.getLogger("lingoroad_ml.runtime_config")

_URL_KEYS: tuple[str, ...] = (
    "GEMINI_BASE_URL",
    "OPENAI_BASE_URL",
    "AZURE_OPENAI_ENDPOINT",
    "EMBEDDING_BASE_URL",
)
_BLOCKED_METADATA_HOSTS = frozenset(
    {
        "localhost",
        "host.docker.internal",
        "169.254.169.254",
        "metadata.google.internal",
        "metadata.goog",
        "metadata",
        "100.100.100.200",
        "fd00:ec2::254",
    }
)
_ALIBABA_METADATA_IP = ipaddress.ip_address("100.100.100.200")
_AWS_IPV6_METADATA_IP = ipaddress.ip_address("fd00:ec2::254")
_STARTUP_PULL_MAX_ATTEMPTS = 3
_STARTUP_PULL_BASE_DELAY_SECONDS = 0.5

SECRET_KEYS = frozenset(
    {
        "GEMINI_API_KEY",
        "OPENAI_API_KEY",
        "AZURE_OPENAI_API_KEY",
        "AZURE_SPEECH_KEY",
    }
)

MANAGED_KEYS: tuple[str, ...] = (
    "ACTIVE_LLM_PROVIDER",
    "GEMINI_API_KEY",
    "GEMINI_BASE_URL",
    "OPENAI_API_KEY",
    "OPENAI_BASE_URL",
    "AZURE_OPENAI_API_KEY",
    "AZURE_OPENAI_ENDPOINT",
    "AZURE_OPENAI_DEPLOYMENT_NAME",
    "AZURE_OPENAI_API_VERSION",
    "LINGOROAD_LLM_MODEL_VERSION",
    "SPEAKING_CONTENT_MODEL",
    "EMBEDDING_MODEL",
    "EMBEDDING_BASE_URL",
    "AZURE_SPEECH_KEY",
    "AZURE_SPEECH_REGION",
)

BASE_ENV: dict[str, str | None] = {key: os.environ.get(key) for key in MANAGED_KEYS}
_LOCK = threading.Lock()
_ACTIVE_OVERRIDES: dict[str, str] = {}
_MASKED_AZURE_DEPLOYMENT = False


def _resolve_effective_provider_from_env() -> str:
    mode = (os.environ.get("ACTIVE_LLM_PROVIDER") or "auto").strip().lower()
    if mode in {"gemini", "openai", "azure_openai"}:
        return mode
    has_azure = bool(
        clean_api_key(os.environ.get("AZURE_OPENAI_API_KEY"))
        and clean_endpoint_url(os.environ.get("AZURE_OPENAI_ENDPOINT"))
    )
    if has_azure:
        return "azure_openai"
    if clean_api_key(os.environ.get("OPENAI_API_KEY")):
        return "openai"
    if clean_api_key(os.environ.get("GEMINI_API_KEY")):
        return "gemini"
    return "none"


def _clear_client_caches() -> None:
    try:
        from lingoroad_ml.serving import llm_routes

        llm_routes._client.cache_clear()
        if hasattr(llm_routes, "_async_client"):
            llm_routes._async_client.cache_clear()
    except Exception:
        pass
    try:
        from lingoroad_ml.llm import rag

        rag._embedding_client.cache_clear()
    except Exception:
        pass


def get_internal_token() -> str:
    """Return the configured internal service token, falling back to ML_INTERNAL_TOKEN."""
    return (
        os.environ.get("LINGOROAD_ML_INTERNAL_TOKEN")
        or os.environ.get("ML_INTERNAL_TOKEN")
        or ""
    ).strip()


def get_env_snapshot() -> dict[str, str]:
    """Return an atomic snapshot of non-empty environment variables under _LOCK."""
    with _LOCK:
        snapshot: dict[str, str] = {}
        for key, value in os.environ.items():
            stripped = value.strip()
            if stripped:
                snapshot[key] = stripped
        return snapshot


def _parse_c_ipv4_int(token: str) -> int:
    if token.startswith("0x"):
        return int(token, 16)
    if len(token) > 1 and token.startswith("0"):
        return int(token, 8)
    return int(token, 10)


def _parse_ip_address(host: str) -> ipaddress.IPv4Address | ipaddress.IPv6Address | None:
    try:
        return ipaddress.ip_address(host)
    except ValueError:
        pass
    if re.fullmatch(r"(?:0x[0-9a-f]+|0[0-7]+|[0-9]+)", host):
        try:
            num = _parse_c_ipv4_int(host)
            if 0 <= num <= 0xFFFFFFFF:
                return ipaddress.IPv4Address(num)
        except ValueError:
            return None
    parts = host.split(".")
    if len(parts) == 4 and all(
        re.fullmatch(r"(?:0x[0-9a-f]+|0[0-7]+|[0-9]+)", part) for part in parts
    ):
        try:
            octets = [_parse_c_ipv4_int(part) for part in parts]
            if all(0 <= octet <= 255 for octet in octets):
                return ipaddress.IPv4Address(".".join(str(o) for o in octets))
        except ValueError:
            return None
    return None


def is_safe_ai_url(raw_url: str) -> bool:
    """Validate that an AI provider URL is HTTPS (unless insecure URLs are explicitly allowed) and non-internal."""
    try:
        parsed = urlparse(raw_url.strip())
    except ValueError:
        return False

    allow_http = os.environ.get("LINGOROAD_ALLOW_INSECURE_AI_URLS", "").strip().lower() == "true"
    allowed_schemes = {"https", "http"} if allow_http else {"https"}
    if parsed.scheme not in allowed_schemes or not parsed.hostname:
        return False
    if parsed.username or parsed.password:
        return False

    host = parsed.hostname.lower().rstrip(".")
    if (
        not host
        or host in _BLOCKED_METADATA_HOSTS
        or host.endswith(".localhost")
        or host.endswith(".internal")
    ):
        return False

    addr = _parse_ip_address(host)
    if addr is None:
        return not host.startswith("169.254.") and not host.startswith("fe80:")

    if isinstance(addr, ipaddress.IPv6Address) and addr.ipv4_mapped is not None:
        addr = addr.ipv4_mapped

    if (
        addr.is_private
        or addr.is_loopback
        or addr.is_link_local
        or addr.is_reserved
        or addr.is_multicast
        or addr.is_unspecified
        or addr == _ALIBABA_METADATA_IP
        or addr == _AWS_IPV6_METADATA_IP
    ):
        return False
    return True


def validate_safe_ai_urls(config: dict[str, Any]) -> str | None:
    """Validate all AI provider URL keys in config; return error message or None."""
    for key in _URL_KEYS:
        raw = config.get(key)
        if raw is None:
            continue
        cleaned = str(raw).strip()
        if not cleaned:
            continue
        if not is_safe_ai_url(cleaned):
            return f"URL không hợp lệ hoặc không được phép trỏ tới địa chỉ nội bộ/không an toàn ({key})."
    return None


def sanitize_error_detail(exc: Exception, config: dict[str, str] | None = None) -> str:
    """Redact any configured secret values from exception details before returning to callers."""
    detail = str(exc).strip() or type(exc).__name__
    source = config if config is not None else get_env_snapshot()
    for secret_key in SECRET_KEYS:
        secret_val = source.get(secret_key, "").strip()
        if secret_val and len(secret_val) >= 4 and secret_val in detail:
            detail = detail.replace(secret_val, "[REDACTED]")
    if len(detail) > 260:
        detail = detail[:257] + "..."
    return detail


def get_setting(key: str, default: str = "") -> str:
    value = os.environ.get(key)
    if value is None:
        return default
    stripped = value.strip()
    return stripped if stripped else default


def get_baseline_env() -> dict[str, str]:
    """Return managed settings without active DB runtime overrides (respecting BASE_ENV & test env)."""
    with _LOCK:
        baseline: dict[str, str] = {}
        for key in MANAGED_KEYS:
            if key in _ACTIVE_OVERRIDES or (
                key == "AZURE_OPENAI_DEPLOYMENT_NAME" and _MASKED_AZURE_DEPLOYMENT
            ):
                raw = BASE_ENV.get(key)
            else:
                raw = os.environ.get(key)
            if raw is not None:
                stripped = str(raw).strip()
                if stripped:
                    baseline[key] = stripped
        return baseline


def apply_runtime_config(overrides: dict[str, Any] | None) -> dict[str, Any]:
    """Replace active runtime overrides over BASE_ENV and clear cached LLM clients."""
    global _MASKED_AZURE_DEPLOYMENT
    clean_overrides: dict[str, str] = {}
    if overrides:
        for key in MANAGED_KEYS:
            raw = overrides.get(key)
            if raw is None:
                continue
            val = str(raw).strip()
            if val:
                clean_overrides[key] = val

    with _LOCK:
        for key in MANAGED_KEYS:
            base_val = BASE_ENV.get(key)
            if base_val is None:
                os.environ.pop(key, None)
            else:
                os.environ[key] = base_val

        _ACTIVE_OVERRIDES.clear()
        for key, val in clean_overrides.items():
            os.environ[key] = val
            _ACTIVE_OVERRIDES[key] = val

        # Prevent stored AZURE_OPENAI_DEPLOYMENT_NAME from overriding LINGOROAD_LLM_MODEL_VERSION
        # in downstream LLM modules when the active provider is Gemini or OpenAI.
        effective_provider = _resolve_effective_provider_from_env()
        if effective_provider != "azure_openai" and "AZURE_OPENAI_DEPLOYMENT_NAME" in os.environ:
            os.environ.pop("AZURE_OPENAI_DEPLOYMENT_NAME", None)
            _MASKED_AZURE_DEPLOYMENT = True
        else:
            _MASKED_AZURE_DEPLOYMENT = False

        _clear_client_caches()

    return get_env_status()


def reset_runtime_config() -> dict[str, Any]:
    """Restore all managed keys back to the process's initial .env/environment values."""
    return apply_runtime_config({})


def get_env_status() -> dict[str, Any]:
    """Return non-sensitive status of all managed AI configuration keys."""
    with _LOCK:
        items: dict[str, dict[str, Any]] = {}
        for key in MANAGED_KEYS:
            has_override = key in _ACTIVE_OVERRIDES
            base_val = (BASE_ENV.get(key) or "").strip()
            env_configured = bool(base_val)
            if has_override:
                current_val = _ACTIVE_OVERRIDES[key]
            elif key == "AZURE_OPENAI_DEPLOYMENT_NAME" and _MASKED_AZURE_DEPLOYMENT:
                current_val = base_val
            else:
                current_val = (os.environ.get(key) or "").strip()

            if has_override:
                source = "database"
            elif env_configured:
                source = "env"
            else:
                source = "none"

            entry: dict[str, Any] = {
                "configured": bool(current_val),
                "envConfigured": env_configured,
                "activeSource": source,
            }
            if key not in SECRET_KEYS:
                entry["value"] = current_val or None
                entry["envValue"] = base_val or None
            items[key] = entry

        return {
            "activeProvider": get_setting("ACTIVE_LLM_PROVIDER", "auto").lower(),
            "hasDatabaseOverrides": bool(_ACTIVE_OVERRIDES),
            "keys": items,
        }


async def pull_from_backend_on_startup() -> bool:
    """Pull encrypted-at-rest AI config from Backend on startup if BACKEND_INTERNAL_URL is set."""
    backend_url = os.environ.get("BACKEND_INTERNAL_URL", "").strip().rstrip("/")
    if not backend_url:
        return False

    token = get_internal_token()
    headers = {"x-internal-token": token} if token else {}

    for attempt in range(_STARTUP_PULL_MAX_ATTEMPTS):
        try:
            async with httpx.AsyncClient(timeout=4.0, follow_redirects=False) as client:
                res = await client.get(
                    f"{backend_url}/internal/ai-config/runtime",
                    headers=headers,
                )
            if res.status_code == 200:
                payload = res.json()
                if isinstance(payload, dict) and payload.get("active") is True:
                    overrides = payload.get("overrides")
                    if isinstance(overrides, dict):
                        url_error = validate_safe_ai_urls(overrides)
                        if url_error:
                            logger.warning(
                                "Startup AI config pull rejected unsafe URL (%s); continuing with local env.",
                                url_error,
                            )
                            return False
                        apply_runtime_config(overrides)
                        logger.info("Applied runtime AI config from Backend on startup.")
                        return True
                return False

            if res.status_code < 500:
                logger.warning(
                    "Startup AI config pull returned HTTP %s; continuing with local env.",
                    res.status_code,
                )
                return False

            logger.warning(
                "Startup AI config pull attempt %s/%s returned HTTP %s.",
                attempt + 1,
                _STARTUP_PULL_MAX_ATTEMPTS,
                res.status_code,
            )
        except Exception as exc:
            logger.warning(
                "Startup AI config pull attempt %s/%s failed (%s).",
                attempt + 1,
                _STARTUP_PULL_MAX_ATTEMPTS,
                type(exc).__name__,
            )

        if attempt + 1 < _STARTUP_PULL_MAX_ATTEMPTS:
            await asyncio.sleep(_STARTUP_PULL_BASE_DELAY_SECONDS * (2**attempt))

    return False
