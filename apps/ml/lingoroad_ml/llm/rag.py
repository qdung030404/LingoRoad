"""Tiny numpy vector store (corpus is small; FAISS unnecessary — noted in brainstorm doc)."""
from collections.abc import Callable, Iterator
import json
from functools import lru_cache
from pathlib import Path
from typing import Any
import numpy as np

from lingoroad_ml.llm.model_compat import clean_api_key, clean_endpoint_url

DEFAULT_OPENAI_BASE_URL = "https://api.openai.com/v1"
DEFAULT_GEMINI_BASE_URL = "https://generativelanguage.googleapis.com/v1beta/openai/"
_DEFAULT_EMBEDDING_TIMEOUT_SECONDS = 30.0


def _chunks(corpus_dir: Path, size: int = 800) -> Iterator[str]:
    for f in sorted(Path(corpus_dir).glob("*.md")):
        text = f.read_text(encoding="utf-8")
        for i in range(0, len(text), size):
            yield text[i: i + size]


def build_index(corpus_dir: Path, out_path: Path, embed_fn: Callable[[list[str]], np.ndarray]) -> None:
    chunks = list(_chunks(corpus_dir))
    vecs = embed_fn(chunks)
    np.savez(out_path, vecs=vecs)
    Path(str(out_path) + ".chunks.json").write_text(
        json.dumps(chunks, ensure_ascii=False), encoding="utf-8")


@lru_cache(maxsize=4)
def _load_index_cached(
    resolved_path: str,
    npz_mtime_ns: int,
    chunks_mtime_ns: int,
) -> tuple[np.ndarray, np.ndarray, tuple[str, ...]]:
    del npz_mtime_ns, chunks_mtime_ns
    with np.load(resolved_path) as data:
        vecs = np.array(data["vecs"], copy=True)
    norms = np.linalg.norm(vecs, axis=1) if len(vecs) > 0 else np.empty((0,), dtype=np.float32)
    chunks = tuple(json.loads(Path(resolved_path + ".chunks.json").read_text(encoding="utf-8")))
    return vecs, norms, chunks


def retrieve(
    query: str,
    index_path: Path,
    embed_fn: Callable[[list[str]], np.ndarray],
    k: int = 3,
) -> list[str]:
    if k <= 0:
        return []
    resolved = Path(index_path).resolve()
    chunks_path = Path(str(resolved) + ".chunks.json")
    vecs, norms, chunks = _load_index_cached(
        str(resolved),
        resolved.stat().st_mtime_ns,
        chunks_path.stat().st_mtime_ns,
    )
    if len(vecs) == 0:
        return []
    qv = embed_fn([query])[0]
    if vecs.shape[1] != qv.shape[0]:
        raise ValueError(
            f"Embedding dimension mismatch: index vector dim is {vecs.shape[1]}, "
            f"but query vector dim is {qv.shape[0]}. Rebuild the index with the same embedding model."
        )
    sims = (vecs @ qv) / (norms * np.linalg.norm(qv) + 1e-9)
    return [chunks[i] for i in np.argsort(-sims)[:k]]


@lru_cache
def _embedding_client() -> Any:
    from openai import AzureOpenAI, OpenAI
    from lingoroad_ml.serving import runtime_config

    env = runtime_config.get_env_snapshot()
    mode = (env.get("ACTIVE_LLM_PROVIDER") or "auto").strip().lower()
    azure_key = clean_api_key(env.get("AZURE_OPENAI_API_KEY"))
    azure_endpoint = clean_endpoint_url(env.get("AZURE_OPENAI_ENDPOINT"))
    gemini_key = clean_api_key(env.get("GEMINI_API_KEY"))
    openai_key = clean_api_key(env.get("OPENAI_API_KEY"))
    embed_base_url = clean_endpoint_url(env.get("EMBEDDING_BASE_URL"))

    if embed_base_url:
        api_key = (
            openai_key if mode == "openai" and openai_key
            else gemini_key if mode == "gemini" and gemini_key
            else azure_key if mode == "azure_openai" and azure_key
            else gemini_key or openai_key or azure_key
        )
        if not api_key:
            raise RuntimeError("Embedding API key is not configured for EMBEDDING_BASE_URL.")
        return OpenAI(
            api_key=api_key,
            base_url=embed_base_url,
            timeout=_DEFAULT_EMBEDDING_TIMEOUT_SECONDS,
        )

    if mode == "azure_openai":
        if not (azure_key and azure_endpoint):
            raise RuntimeError("AZURE_OPENAI_API_KEY and AZURE_OPENAI_ENDPOINT are required for embedding.")
        api_version = (env.get("AZURE_OPENAI_API_VERSION") or "2024-08-01-preview").strip()
        return AzureOpenAI(
            api_key=azure_key,
            azure_endpoint=azure_endpoint,
            api_version=api_version,
            timeout=_DEFAULT_EMBEDDING_TIMEOUT_SECONDS,
        )

    if mode == "openai":
        if not openai_key:
            raise RuntimeError("OPENAI_API_KEY is required for embedding.")
        openai_base_url = clean_endpoint_url(env.get("OPENAI_BASE_URL")) or DEFAULT_OPENAI_BASE_URL
        return OpenAI(
            api_key=openai_key,
            base_url=openai_base_url,
            timeout=_DEFAULT_EMBEDDING_TIMEOUT_SECONDS,
        )

    if mode == "gemini":
        if not gemini_key:
            raise RuntimeError("GEMINI_API_KEY is required for embedding.")
        gemini_base_url = clean_endpoint_url(env.get("GEMINI_BASE_URL")) or DEFAULT_GEMINI_BASE_URL
        return OpenAI(
            api_key=gemini_key,
            base_url=gemini_base_url,
            timeout=_DEFAULT_EMBEDDING_TIMEOUT_SECONDS,
        )

    if azure_key and azure_endpoint:
        api_version = (env.get("AZURE_OPENAI_API_VERSION") or "2024-08-01-preview").strip()
        return AzureOpenAI(
            api_key=azure_key,
            azure_endpoint=azure_endpoint,
            api_version=api_version,
            timeout=_DEFAULT_EMBEDDING_TIMEOUT_SECONDS,
        )

    if gemini_key:
        base_url = clean_endpoint_url(env.get("GEMINI_BASE_URL")) or DEFAULT_GEMINI_BASE_URL
        api_key = gemini_key
    elif openai_key:
        base_url = clean_endpoint_url(env.get("OPENAI_BASE_URL")) or DEFAULT_OPENAI_BASE_URL
        api_key = openai_key
    else:
        raise RuntimeError("Neither GEMINI_API_KEY nor OPENAI_API_KEY is configured for embedding.")

    return OpenAI(
        api_key=api_key,
        base_url=base_url,
        timeout=_DEFAULT_EMBEDDING_TIMEOUT_SECONDS,
    )


def gemini_embed(texts: list[str]) -> np.ndarray:
    from lingoroad_ml.serving import runtime_config

    env = runtime_config.get_env_snapshot()
    mode = (env.get("ACTIVE_LLM_PROVIDER") or "auto").strip().lower()
    has_azure = bool(
        clean_api_key(env.get("AZURE_OPENAI_API_KEY"))
        and clean_endpoint_url(env.get("AZURE_OPENAI_ENDPOINT"))
    )
    has_openai = bool(clean_api_key(env.get("OPENAI_API_KEY")))
    has_gemini = bool(clean_api_key(env.get("GEMINI_API_KEY")))
    uses_openai_family = (
        mode in {"openai", "azure_openai"}
        or (mode == "auto" and (has_azure or (has_openai and not has_gemini)))
    )
    default_model = "text-embedding-3-small" if uses_openai_family else "gemini-embedding-001"
    model = (env.get("EMBEDDING_MODEL") or "").strip() or default_model
    client = _embedding_client()
    resp = client.embeddings.create(model=model, input=texts)
    return np.array([d.embedding for d in resp.data], dtype=np.float32)
