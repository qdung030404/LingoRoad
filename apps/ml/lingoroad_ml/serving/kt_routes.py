import os
import threading
from pathlib import Path
import torch
from fastapi import APIRouter
from fastapi.responses import JSONResponse
from pydantic import BaseModel, Field
from lingoroad_ml.kt.saint_plus import SAINTPlus

router = APIRouter()
_ML_ROOT = Path(__file__).resolve().parents[2]
_DEFAULT_KT_CHECKPOINT = _ML_ROOT / "checkpoints" / "saint_plus.pt"
_LOAD_LOCK = threading.Lock()
_model: SAINTPlus | None = None
_seq_len = 100


def reset_model() -> None:
    global _model
    with _LOAD_LOCK:
        _model = None


def _load() -> SAINTPlus | None:
    global _model, _seq_len
    if _model is not None:
        return _model
    with _LOAD_LOCK:
        if _model is None:
            path = Path(os.environ.get("QG_KT_CHECKPOINT") or _DEFAULT_KT_CHECKPOINT)
            if not path.exists():
                return None
            ckpt = torch.load(path, map_location="cpu", weights_only=False)
            cfg = ckpt["config"]
            _seq_len = cfg["seq_len"]
            model = SAINTPlus(
                cfg["n_questions"],
                d=cfg["d"],
                seq_len=cfg["seq_len"],
                heads=cfg.get("heads", 8),
                layers=cfg.get("layers", 2),
            )
            model.load_state_dict(ckpt["state_dict"])
            model.eval()
            _model = model
    return _model


class KtEvent(BaseModel):
    q_idx: int = Field(..., ge=0)
    part: int = Field(..., ge=0)
    correct: int = Field(..., ge=0, le=1)
    elapsed: float = Field(..., ge=0.0)
    lag: float = Field(..., ge=0.0)


class KtRequest(BaseModel):
    sequence: list[KtEvent]


@router.post("/kt/predict", response_model=None)
def kt_predict(req: KtRequest) -> dict[str, list[float]] | JSONResponse:
    model = _load()
    if model is None:
        return JSONResponse({"error": "model_not_loaded"}, status_code=503)
    n = len(req.sequence)
    if n == 0:
        return {"p_next": []}
    seq = req.sequence[-_seq_len:]
    L = len(seq)
    batch = {
        "q": torch.tensor([[e.q_idx for e in seq]]),
        "part": torch.tensor([[e.part for e in seq]]),
        "correct": torch.tensor([[e.correct for e in seq]]),
        "elapsed": torch.tensor([[e.elapsed for e in seq]], dtype=torch.float32),
        "lag": torch.tensor([[e.lag for e in seq]], dtype=torch.float32),
        "mask": torch.ones(1, L),
    }
    with torch.no_grad():
        probs = torch.sigmoid(model(batch))[0].tolist()
    # covers the last min(n, seq_len) events; longer histories are truncated
    return {"p_next": probs}
