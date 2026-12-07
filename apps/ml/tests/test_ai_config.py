"""Tests for runtime AI configuration reload, provider selection, and test endpoints."""
from __future__ import annotations

import asyncio
import os
from types import SimpleNamespace

from fastapi.testclient import TestClient

from lingoroad_ml.llm import rag
from lingoroad_ml.serving import app as serving_app
from lingoroad_ml.serving import ai_config_routes, llm_routes, runtime_config


def test_reload_updates_ready_and_reset_restores_env(monkeypatch):
    monkeypatch.delenv("GEMINI_API_KEY", raising=False)
    monkeypatch.delenv("OPENAI_API_KEY", raising=False)
    monkeypatch.delenv("AZURE_OPENAI_API_KEY", raising=False)
    monkeypatch.delenv("SPEAKING_CONTENT_MODEL", raising=False)
    monkeypatch.setitem(runtime_config.BASE_ENV, "GEMINI_API_KEY", None)
    monkeypatch.setitem(runtime_config.BASE_ENV, "OPENAI_API_KEY", None)
    monkeypatch.setitem(runtime_config.BASE_ENV, "AZURE_OPENAI_API_KEY", None)
    monkeypatch.setitem(runtime_config.BASE_ENV, "SPEAKING_CONTENT_MODEL", None)
    monkeypatch.setitem(runtime_config.BASE_ENV, "ACTIVE_LLM_PROVIDER", None)
    monkeypatch.setenv("LINGOROAD_ML_INTERNAL_TOKEN", "test-internal-token-32-chars-ok!!")

    client = TestClient(serving_app.app)
    headers = {"x-internal-token": "test-internal-token-32-chars-ok!!"}

    # Initially missing_config
    ready_before = client.get("/ready").json()
    assert ready_before["components"]["llm"] == "missing_config"
    assert ready_before["components"]["speaking_content"] == "missing_config"

    # Reload via internal endpoint
    res = client.post(
        "/internal/ai-config/reload",
        headers=headers,
        json={
            "overrides": {
                "ACTIVE_LLM_PROVIDER": "gemini",
                "GEMINI_API_KEY": "AIzaSyRuntimeOverrideSecret",
                "SPEAKING_CONTENT_MODEL": "gemini-2.5-flash",
            }
        },
    )
    assert res.status_code == 200
    assert res.json()["synced"] is True

    # /ready must immediately reflect ready
    ready_after = client.get("/ready").json()
    assert ready_after["components"]["llm"] == "ready"
    assert ready_after["components"]["speaking_content"] == "ready"

    # /internal/ai-config/status must NEVER leak secret values
    status_res = client.get("/internal/ai-config/status", headers=headers)
    assert status_res.status_code == 200
    assert "AIzaSyRuntimeOverrideSecret" not in status_res.text
    assert status_res.json()["keys"]["GEMINI_API_KEY"]["configured"] is True
    assert status_res.json()["keys"]["GEMINI_API_KEY"]["activeSource"] == "database"

    # Reset back to BASE_ENV
    reset_res = client.post(
        "/internal/ai-config/reload",
        headers=headers,
        json={"reset": True},
    )
    assert reset_res.status_code == 200
    ready_reset = client.get("/ready").json()
    assert ready_reset["components"]["llm"] == "missing_config"
    assert ready_reset["components"]["speaking_content"] == "missing_config"


def test_active_llm_provider_routing(monkeypatch):
    cfg = {
        "ACTIVE_LLM_PROVIDER": "gemini",
        "OPENAI_API_KEY": "sk-openai",
        "GEMINI_API_KEY": "AIza-gemini",
    }
    _client_g, provider_g, default_g = llm_routes.build_ephemeral_llm_client(cfg)
    assert provider_g == "gemini"
    assert default_g == "gemini-2.5-flash"

    cfg["ACTIVE_LLM_PROVIDER"] = "openai"
    _client_o, provider_o, default_o = llm_routes.build_ephemeral_llm_client(cfg)
    assert provider_o == "openai"
    assert default_o == "gpt-4o-mini"


def test_internal_test_endpoint_does_not_mutate_env(monkeypatch):
    monkeypatch.delenv("GEMINI_API_KEY", raising=False)
    monkeypatch.setenv("LINGOROAD_ML_INTERNAL_TOKEN", "test-internal-token-32-chars-ok!!")

    class _DummyCompletions:
        @staticmethod
        def create(**_kwargs):
            return SimpleNamespace(
                choices=[SimpleNamespace(message=SimpleNamespace(content="OK"))]
            )

    class _DummyClient:
        chat = SimpleNamespace(completions=_DummyCompletions())

    monkeypatch.setattr(
        llm_routes,
        "build_ephemeral_llm_client",
        lambda _cfg: (_DummyClient(), "gemini", "gemini-2.5-flash"),
    )

    client = TestClient(serving_app.app)
    res = client.post(
        "/internal/ai-config/test",
        headers={"x-internal-token": "test-internal-token-32-chars-ok!!"},
        json={
            "target": "llm",
            "overrides": {
                "ACTIVE_LLM_PROVIDER": "gemini",
                "GEMINI_API_KEY": "AIzaSyDraftOnly",
                "LINGOROAD_LLM_MODEL_VERSION": "gemini-2.5-flash",
            },
        },
    )
    assert res.status_code == 200
    body = res.json()
    assert body["ok"] is True
    assert body["provider"] == "gemini"
    assert body["model"] == "gemini-2.5-flash"
    assert os.environ.get("GEMINI_API_KEY") is None


def test_internal_test_azure_speech_endpoint(monkeypatch):
    monkeypatch.setenv("LINGOROAD_ML_INTERNAL_TOKEN", "test-internal-token-32-chars-ok!!")

    class _FakeResponse:
        status_code = 200
        text = "fake-sts-jwt-token"

    class _FakeAsyncClient:
        def __init__(self, **_kwargs):
            pass

        async def __aenter__(self):
            return self

        async def __aexit__(self, *_args):
            return False

        async def post(self, url, headers=None):
            assert "southeastasia.api.cognitive.microsoft.com/sts/v1.0/issueToken" in url
            assert headers["Ocp-Apim-Subscription-Key"] == "speech-key-123"
            return _FakeResponse()

    monkeypatch.setattr(ai_config_routes.httpx, "AsyncClient", _FakeAsyncClient)

    client = TestClient(serving_app.app)
    res = client.post(
        "/internal/ai-config/test",
        headers={"x-internal-token": "test-internal-token-32-chars-ok!!"},
        json={
            "target": "azure_speech",
            "overrides": {
                "AZURE_SPEECH_KEY": "speech-key-123",
                "AZURE_SPEECH_REGION": "southeastasia",
            },
        },
    )
    assert res.status_code == 200
    body = res.json()
    assert body["ok"] is True
    assert body["target"] == "azure_speech"
    assert body["model"] == "southeastasia"


def test_internal_models_endpoint_strips_gemini_prefix_and_handles_azure(monkeypatch):
    monkeypatch.delenv("GEMINI_API_KEY", raising=False)
    monkeypatch.setenv("LINGOROAD_ML_INTERNAL_TOKEN", "test-internal-token-32-chars-ok!!")

    class _FakeModels:
        @staticmethod
        def list():
            return SimpleNamespace(
                data=[
                    SimpleNamespace(id="models/gemini-2.5-flash"),
                    SimpleNamespace(id="models/gemini-2.5-pro"),
                    SimpleNamespace(id="models/gemini-2.5-flash"),
                ]
            )

    class _FakeClient:
        models = _FakeModels()

    monkeypatch.setattr(
        llm_routes,
        "build_ephemeral_llm_client",
        lambda cfg: (
            _FakeClient(),
            "azure_openai" if cfg.get("ACTIVE_LLM_PROVIDER") == "azure_openai" else "gemini",
            "gemini-2.5-flash",
        ),
    )

    client = TestClient(serving_app.app)
    headers = {"x-internal-token": "test-internal-token-32-chars-ok!!"}

    res_gemini = client.post(
        "/internal/ai-config/models",
        headers=headers,
        json={"overrides": {"ACTIVE_LLM_PROVIDER": "gemini", "GEMINI_API_KEY": "AIzaDraft"}},
    )
    assert res_gemini.status_code == 200
    body_g = res_gemini.json()
    assert body_g["ok"] is True
    assert body_g["models"] == ["gemini-2.5-flash", "gemini-2.5-pro"]
    assert os.environ.get("GEMINI_API_KEY") is None

    res_azure = client.post(
        "/internal/ai-config/models",
        headers=headers,
        json={
            "overrides": {
                "ACTIVE_LLM_PROVIDER": "azure_openai",
                "AZURE_OPENAI_DEPLOYMENT_NAME": "gpt-4.1-mini",
            }
        },
    )
    assert res_azure.status_code == 200
    assert res_azure.json()["models"] == ["gpt-4.1-mini"]


def test_merge_config_preserves_base_env_when_overrides_are_none(monkeypatch):
    monkeypatch.setenv("GEMINI_API_KEY", "AIzaFromBaseEnv")
    monkeypatch.setenv("AZURE_SPEECH_KEY", "speech-from-env")
    monkeypatch.setenv("AZURE_SPEECH_REGION", "southeastasia")
    monkeypatch.setitem(runtime_config.BASE_ENV, "GEMINI_API_KEY", "AIzaFromBaseEnv")
    monkeypatch.setitem(runtime_config.BASE_ENV, "AZURE_SPEECH_KEY", "speech-from-env")
    monkeypatch.setitem(runtime_config.BASE_ENV, "AZURE_SPEECH_REGION", "southeastasia")
    monkeypatch.setitem(runtime_config.BASE_ENV, "LINGOROAD_LLM_MODEL_VERSION", "gemini-2.5-flash")

    try:
        runtime_config.apply_runtime_config(
            {
                "ACTIVE_LLM_PROVIDER": "gemini",
                "LINGOROAD_LLM_MODEL_VERSION": "gemini-2.5-pro",
            }
        )
        merged = ai_config_routes._merge_config(
            {
                "ACTIVE_LLM_PROVIDER": "gemini",
                "GEMINI_API_KEY": None,
                "AZURE_SPEECH_KEY": None,
                "AZURE_SPEECH_REGION": None,
                "LINGOROAD_LLM_MODEL_VERSION": None,
            }
        )
        assert merged["GEMINI_API_KEY"] == "AIzaFromBaseEnv"
        assert merged["AZURE_SPEECH_KEY"] == "speech-from-env"
        assert merged["AZURE_SPEECH_REGION"] == "southeastasia"
        assert merged["LINGOROAD_LLM_MODEL_VERSION"] == "gemini-2.5-flash"
    finally:
        runtime_config.reset_runtime_config()


def test_switching_away_from_azure_masks_deployment_name_in_env(monkeypatch):
    for key in (
        "ACTIVE_LLM_PROVIDER",
        "GEMINI_API_KEY",
        "AZURE_OPENAI_API_KEY",
        "AZURE_OPENAI_ENDPOINT",
        "AZURE_OPENAI_DEPLOYMENT_NAME",
        "LINGOROAD_LLM_MODEL_VERSION",
    ):
        monkeypatch.delenv(key, raising=False)
        monkeypatch.setitem(runtime_config.BASE_ENV, key, None)

    try:
        status_gemini = runtime_config.apply_runtime_config(
            {
                "ACTIVE_LLM_PROVIDER": "gemini",
                "GEMINI_API_KEY": "AIzaGeminiKey",
                "LINGOROAD_LLM_MODEL_VERSION": "gemini-2.5-flash",
                "AZURE_OPENAI_API_KEY": "az-key",
                "AZURE_OPENAI_ENDPOINT": "https://demo.openai.azure.com",
                "AZURE_OPENAI_DEPLOYMENT_NAME": "azure-deploy-gpt4o",
            }
        )
        assert os.environ.get("AZURE_OPENAI_DEPLOYMENT_NAME") is None
        assert status_gemini["keys"]["AZURE_OPENAI_DEPLOYMENT_NAME"]["value"] == "azure-deploy-gpt4o"

        runtime_config.apply_runtime_config(
            {
                "ACTIVE_LLM_PROVIDER": "azure_openai",
                "GEMINI_API_KEY": "AIzaGeminiKey",
                "LINGOROAD_LLM_MODEL_VERSION": "gemini-2.5-flash",
                "AZURE_OPENAI_API_KEY": "az-key",
                "AZURE_OPENAI_ENDPOINT": "https://demo.openai.azure.com",
                "AZURE_OPENAI_DEPLOYMENT_NAME": "azure-deploy-gpt4o",
            }
        )
        assert os.environ.get("AZURE_OPENAI_DEPLOYMENT_NAME") == "azure-deploy-gpt4o"
    finally:
        runtime_config.reset_runtime_config()


def test_smoke_test_model_selection_reasoning_tokens_and_ssrf_guard(monkeypatch):
    monkeypatch.setenv("LINGOROAD_ML_INTERNAL_TOKEN", "test-internal-token-32-chars-ok!!")
    captured_calls: list[dict] = []

    class _RecordingCompletions:
        @staticmethod
        def create(**kwargs):
            captured_calls.append(kwargs)
            return SimpleNamespace(
                choices=[SimpleNamespace(message=SimpleNamespace(content="OK"))]
            )

    class _RecordingClient:
        chat = SimpleNamespace(completions=_RecordingCompletions())

    monkeypatch.setattr(
        llm_routes,
        "build_ephemeral_llm_client",
        lambda cfg: (
            _RecordingClient(),
            cfg.get("ACTIVE_LLM_PROVIDER", "gemini"),
            "gpt-4o-mini" if cfg.get("ACTIVE_LLM_PROVIDER") == "azure_openai" else "gemini-2.5-flash",
        ),
    )

    client = TestClient(serving_app.app)
    headers = {"x-internal-token": "test-internal-token-32-chars-ok!!"}

    # Azure must prioritize AZURE_OPENAI_DEPLOYMENT_NAME over LINGOROAD_LLM_MODEL_VERSION and support gpt-5 max_completion_tokens
    res_az = client.post(
        "/internal/ai-config/test",
        headers=headers,
        json={
            "target": "llm",
            "overrides": {
                "ACTIVE_LLM_PROVIDER": "azure_openai",
                "AZURE_OPENAI_DEPLOYMENT_NAME": "gpt-5-mini",
                "LINGOROAD_LLM_MODEL_VERSION": "gemini-2.5-flash",
            },
        },
    )
    assert res_az.status_code == 200
    assert res_az.json()["ok"] is True
    assert res_az.json()["model"] == "gpt-5-mini"
    assert captured_calls[-1]["model"] == "gpt-5-mini"
    assert "max_completion_tokens" in captured_calls[-1]
    assert "max_tokens" not in captured_calls[-1]

    # Gemini must ignore AZURE_OPENAI_DEPLOYMENT_NAME when LINGOROAD_LLM_MODEL_VERSION is absent
    res_gem = client.post(
        "/internal/ai-config/test",
        headers=headers,
        json={
            "target": "llm",
            "overrides": {
                "ACTIVE_LLM_PROVIDER": "gemini",
                "AZURE_OPENAI_DEPLOYMENT_NAME": "azure-only-deploy",
            },
        },
    )
    assert res_gem.status_code == 200
    assert res_gem.json()["model"] == "gemini-2.5-flash"

    # SSRF defense-in-depth blocks IPv4-mapped IPv6, numeric/hex/octal IPv4, trailing dot metadata, AWS IPv6 IMDS, private/loopback IPs, http scheme, and credentials in URL
    for bad_url in (
        "http://[::ffff:169.254.169.254]/latest/meta-data/",
        "http://2852039166/latest/meta-data/",
        "http://0xa9fea9fe/latest/meta-data/",
        "http://0251.0376.0251.0376/latest/meta-data/",
        "http://metadata.google.internal./computeMetadata/v1/",
        "http://[fd00:ec2::254]/latest/meta-data/",
        "https://user:secret@api.openai.com/v1",
        "https://127.0.0.1:8080/v1",
        "https://10.0.0.5/v1",
        "https://192.168.1.10/v1",
        "https://localhost:11434/v1",
        "http://api.openai.com/v1",
    ):
        res_ssrf = client.post(
            "/internal/ai-config/reload",
            headers=headers,
            json={"overrides": {"OPENAI_BASE_URL": bad_url}},
        )
        assert res_ssrf.status_code == 400, f"Expected 400 for {bad_url}"


def test_internal_routes_fail_closed_and_support_ml_internal_token_fallback(monkeypatch):
    monkeypatch.delenv("LINGOROAD_ML_INTERNAL_TOKEN", raising=False)
    monkeypatch.delenv("ML_INTERNAL_TOKEN", raising=False)

    client = TestClient(serving_app.app)
    res_no_token = client.get("/internal/ai-config/status")
    assert res_no_token.status_code == 401

    monkeypatch.setenv("ML_INTERNAL_TOKEN", "fallback-internal-token-32-chars-ok")
    res_bad = client.get("/internal/ai-config/status", headers={"x-internal-token": "wrong"})
    assert res_bad.status_code == 401

    res_ok = client.get(
        "/internal/ai-config/status",
        headers={"x-internal-token": "fallback-internal-token-32-chars-ok"},
    )
    assert res_ok.status_code == 200


def test_pull_from_backend_on_startup_retries_and_rejects_unsafe_urls(monkeypatch):
    monkeypatch.setenv("BACKEND_INTERNAL_URL", "https://backend.example.com")
    monkeypatch.setenv("ML_INTERNAL_TOKEN", "startup-token-32-chars-long-enough")
    monkeypatch.delenv("GEMINI_API_KEY", raising=False)
    monkeypatch.setitem(runtime_config.BASE_ENV, "GEMINI_API_KEY", None)

    attempts = {"count": 0}

    class _Resp:
        def __init__(self, status_code: int, body: dict):
            self.status_code = status_code
            self._body = body

        def json(self):
            return self._body

    class _FakeAsyncClient:
        def __init__(self, **_kwargs):
            pass

        async def __aenter__(self):
            return self

        async def __aexit__(self, *_args):
            return False

        async def get(self, _url, headers=None):
            assert headers == {"x-internal-token": "startup-token-32-chars-long-enough"}
            attempts["count"] += 1
            if attempts["count"] == 1:
                return _Resp(503, {})
            return _Resp(
                200,
                {
                    "active": True,
                    "overrides": {
                        "ACTIVE_LLM_PROVIDER": "gemini",
                        "GEMINI_API_KEY": "AIzaStartupPulled",
                    },
                },
            )

    async def _no_sleep(_seconds: float):
        return None

    monkeypatch.setattr(runtime_config.httpx, "AsyncClient", _FakeAsyncClient)
    monkeypatch.setattr(runtime_config.asyncio, "sleep", _no_sleep)

    try:
        applied = asyncio.run(runtime_config.pull_from_backend_on_startup())
        assert applied is True
        assert attempts["count"] == 2
        assert os.environ.get("GEMINI_API_KEY") == "AIzaStartupPulled"
    finally:
        runtime_config.reset_runtime_config()


def test_sanitize_error_detail_redacts_secrets():
    exc = RuntimeError("Upstream error for key AIzaSuperSecretKey12345 at provider")
    sanitized = ai_config_routes._sanitize_error_detail(
        exc, {"GEMINI_API_KEY": "AIzaSuperSecretKey12345"}
    )
    assert "AIzaSuperSecretKey12345" not in sanitized
    assert "[REDACTED]" in sanitized


def test_rag_embedding_client_provider_routing(monkeypatch):
    for key in (
        "ACTIVE_LLM_PROVIDER",
        "GEMINI_API_KEY",
        "OPENAI_API_KEY",
        "AZURE_OPENAI_API_KEY",
        "AZURE_OPENAI_ENDPOINT",
        "EMBEDDING_BASE_URL",
    ):
        monkeypatch.delenv(key, raising=False)
        monkeypatch.setitem(runtime_config.BASE_ENV, key, None)

    try:
        runtime_config.apply_runtime_config(
            {
                "ACTIVE_LLM_PROVIDER": "gemini",
                "GEMINI_API_KEY": "AIzaEmbedKey",
                "OPENAI_API_KEY": "sk-openai-embed",
            }
        )
        client_g = rag._embedding_client()
        assert "generativelanguage.googleapis.com" in str(client_g.base_url)

        runtime_config.apply_runtime_config(
            {
                "ACTIVE_LLM_PROVIDER": "openai",
                "GEMINI_API_KEY": "AIzaEmbedKey",
                "OPENAI_API_KEY": "sk-openai-embed",
            }
        )
        client_o = rag._embedding_client()
        assert "api.openai.com" in str(client_o.base_url)

        runtime_config.apply_runtime_config(
            {
                "ACTIVE_LLM_PROVIDER": "gemini",
                "GEMINI_API_KEY": "AIzaEmbedKey",
                "EMBEDDING_BASE_URL": "https://embed.example.com/v1",
            }
        )
        client_custom = rag._embedding_client()
        assert "embed.example.com" in str(client_custom.base_url)
    finally:
        runtime_config.reset_runtime_config()
