"""Internal endpoints for reloading and testing AI configuration at runtime."""
from __future__ import annotations

import asyncio
import re
import time
from typing import Any, Literal

import httpx
from fastapi import APIRouter, HTTPException
from openai import AzureOpenAI, OpenAI
from pydantic import BaseModel, Field

from lingoroad_ml.serving import llm_routes, runtime_config

router = APIRouter(prefix="/internal/ai-config", tags=["internal-ai-config"])

_AZURE_REGION_RE = re.compile(r"^[a-z0-9]+$")
_REASONING_MODEL_RE = re.compile(r"^(gpt-5|o1|o3|o4)", re.IGNORECASE)
_PROBE_TIMEOUT_SECONDS = 12.0

_is_safe_ai_url = runtime_config.is_safe_ai_url
_validate_safe_ai_urls = runtime_config.validate_safe_ai_urls
_sanitize_error_detail = runtime_config.sanitize_error_detail


class ReloadAiConfigRequest(BaseModel):
    reset: bool = False
    overrides: dict[str, str | None] = Field(default_factory=dict)


class TestAiConnectionRequest(BaseModel):
    target: Literal["llm", "azure_speech"]
    overrides: dict[str, str | None] = Field(default_factory=dict)


class ListAiModelsRequest(BaseModel):
    overrides: dict[str, str | None] = Field(default_factory=dict)


def _merge_config(overrides: dict[str, str | None]) -> dict[str, str]:
    merged = runtime_config.get_baseline_env()
    for key, val in overrides.items():
        if key not in runtime_config.MANAGED_KEYS:
            continue
        if val is None:
            continue
        cleaned = str(val).strip()
        if cleaned:
            merged[key] = cleaned
    return merged


@router.get("/status")
def get_ai_config_status() -> dict[str, Any]:
    return runtime_config.get_env_status()


@router.post("/reload")
def reload_ai_config(req: ReloadAiConfigRequest) -> dict[str, Any]:
    if req.reset:
        status = runtime_config.reset_runtime_config()
    else:
        url_error = _validate_safe_ai_urls(req.overrides)
        if url_error:
            raise HTTPException(status_code=400, detail=url_error)
        status = runtime_config.apply_runtime_config(req.overrides)
    return {
        "synced": True,
        "status": status,
    }


def _with_probe_options(client: Any, probe_http_client: httpx.Client) -> Any:
    if not hasattr(client, "with_options"):
        return client
    if isinstance(client, (OpenAI, AzureOpenAI)):
        return client.with_options(
            timeout=_PROBE_TIMEOUT_SECONDS,
            max_retries=0,
            http_client=probe_http_client,
        )
    return client.with_options(timeout=_PROBE_TIMEOUT_SECONDS, max_retries=0)


def _run_llm_smoke_test(merged: dict[str, str]) -> dict[str, Any]:
    start = time.perf_counter()
    provider = "unknown"
    model = ""
    probe_http_client = httpx.Client(timeout=_PROBE_TIMEOUT_SECONDS, follow_redirects=False)
    try:
        url_error = _validate_safe_ai_urls(merged)
        if url_error:
            raise ValueError(url_error)

        client, provider, default_model = llm_routes.build_ephemeral_llm_client(merged)
        client = _with_probe_options(client, probe_http_client)

        if provider == "azure_openai":
            model = (
                merged.get("AZURE_OPENAI_DEPLOYMENT_NAME")
                or merged.get("LINGOROAD_LLM_MODEL_VERSION")
                or default_model
            )
        else:
            model = merged.get("LINGOROAD_LLM_MODEL_VERSION") or default_model

        token_kwargs = (
            {"max_completion_tokens": 16}
            if _REASONING_MODEL_RE.match(model)
            else {"max_tokens": 5}
        )
        completion = client.chat.completions.create(
            model=model,
            messages=[{"role": "user", "content": "Reply with OK"}],
            **token_kwargs,
        )
        latency_ms = int((time.perf_counter() - start) * 1000)
        reply = ""
        if getattr(completion, "choices", None):
            reply = (completion.choices[0].message.content or "").strip()
        return {
            "ok": True,
            "target": "llm",
            "provider": provider,
            "model": model,
            "latencyMs": latency_ms,
            "message": f"Kết nối thành công ({provider} / {model}). Phản hồi: {reply or 'OK'}",
        }
    except Exception as exc:
        latency_ms = int((time.perf_counter() - start) * 1000)
        detail = _sanitize_error_detail(exc, merged)
        return {
            "ok": False,
            "target": "llm",
            "provider": provider,
            "model": model or None,
            "latencyMs": latency_ms,
            "message": f"Kiểm tra LLM thất bại: {detail}",
        }
    finally:
        probe_http_client.close()


@router.post("/test")
async def test_ai_connection(req: TestAiConnectionRequest) -> dict[str, Any]:
    merged = _merge_config(req.overrides)

    if req.target == "llm":
        return await asyncio.to_thread(_run_llm_smoke_test, merged)

    start = time.perf_counter()
    key = merged.get("AZURE_SPEECH_KEY", "").strip()
    region = merged.get("AZURE_SPEECH_REGION", "").strip().lower()

    if not key or not region:
        return {
            "ok": False,
            "target": "azure_speech",
            "provider": "azure_speech",
            "model": region or None,
            "latencyMs": 0,
            "message": "Thiếu AZURE_SPEECH_KEY hoặc AZURE_SPEECH_REGION.",
        }

    if not _AZURE_REGION_RE.fullmatch(region):
        return {
            "ok": False,
            "target": "azure_speech",
            "provider": "azure_speech",
            "model": region,
            "latencyMs": 0,
            "message": "AZURE_SPEECH_REGION chỉ được chứa chữ thường và số (ví dụ: southeastasia, eastus).",
        }

    try:
        async with httpx.AsyncClient(timeout=10.0, follow_redirects=False) as client:
            res = await client.post(
                f"https://{region}.api.cognitive.microsoft.com/sts/v1.0/issueToken",
                headers={"Ocp-Apim-Subscription-Key": key},
            )
        latency_ms = int((time.perf_counter() - start) * 1000)
        if res.status_code == 200 and res.text.strip():
            return {
                "ok": True,
                "target": "azure_speech",
                "provider": "azure_speech",
                "model": region,
                "latencyMs": latency_ms,
                "message": f"Xác thực Azure Speech thành công tại region '{region}'.",
            }
        return {
            "ok": False,
            "target": "azure_speech",
            "provider": "azure_speech",
            "model": region,
            "latencyMs": latency_ms,
            "message": f"Azure Speech trả về HTTP {res.status_code}. Kiểm tra lại Key và Region.",
        }
    except Exception as exc:
        latency_ms = int((time.perf_counter() - start) * 1000)
        return {
            "ok": False,
            "target": "azure_speech",
            "provider": "azure_speech",
            "model": region,
            "latencyMs": latency_ms,
            "message": f"Không thể kết nối Azure Speech STS: {type(exc).__name__}",
        }


def _fetch_available_models_sync(merged: dict[str, str]) -> dict[str, Any]:
    provider = "unknown"
    probe_http_client = httpx.Client(timeout=_PROBE_TIMEOUT_SECONDS, follow_redirects=False)
    try:
        url_error = _validate_safe_ai_urls(merged)
        if url_error:
            raise ValueError(url_error)

        client, provider, _default_model = llm_routes.build_ephemeral_llm_client(merged)
        client = _with_probe_options(client, probe_http_client)
        if provider == "azure_openai":
            deployment = (merged.get("AZURE_OPENAI_DEPLOYMENT_NAME") or "").strip()
            models = [deployment] if deployment else []
            msg = (
                f"Azure OpenAI sử dụng Deployment Name: {deployment}."
                if deployment
                else "Azure OpenAI không hỗ trợ liệt kê deployment qua API key; hãy nhập DEPLOYMENT_NAME ở thẻ Azure OpenAI."
            )
            return {
                "ok": True,
                "provider": provider,
                "models": models,
                "message": msg,
            }

        page = client.models.list()
        raw_items = getattr(page, "data", None) or []
        seen: set[str] = set()
        models: list[str] = []
        for item in raw_items:
            model_id = str(getattr(item, "id", "") or "").strip()
            if not model_id:
                continue
            if provider == "gemini" and model_id.startswith("models/"):
                model_id = model_id[len("models/"):]
            if model_id not in seen:
                seen.add(model_id)
                models.append(model_id)

        models.sort()
        if len(models) > 200:
            models = models[:200]

        return {
            "ok": True,
            "provider": provider,
            "models": models,
            "message": f"Đã tải {len(models)} model từ {provider}.",
        }
    except Exception as exc:
        detail = _sanitize_error_detail(exc, merged)
        return {
            "ok": False,
            "provider": provider,
            "models": [],
            "message": f"Không thể tải danh sách model: {detail}",
        }
    finally:
        probe_http_client.close()


@router.post("/models")
async def list_available_models(req: ListAiModelsRequest) -> dict[str, Any]:
    merged = _merge_config(req.overrides)
    return await asyncio.to_thread(_fetch_available_models_sync, merged)
