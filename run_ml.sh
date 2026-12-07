#!/usr/bin/env bash
# ==============================================================================
# LingoRoad AI/ML Microservice Launcher Script (Python FastAPI) - Linux
# ==============================================================================
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ML_DIR="$SCRIPT_DIR/apps/ml"
VENV_PYTHON="$ML_DIR/.venv/bin/python"
VENV_UVICORN="$ML_DIR/.venv/bin/uvicorn"

if [[ -x "$VENV_PYTHON" ]] && [[ -x "$VENV_UVICORN" ]]; then
    echo -e "\033[36m>>> Khoi chay LingoRoad AI/ML Service tai: http://localhost:8001\033[0m"
    cd "$ML_DIR"
    exec "$VENV_UVICORN" lingoroad_ml.serving.app:app --host 0.0.0.0 --port 8001 --reload "$@"
fi

PYTHON_BIN=""
if [[ -x "$VENV_PYTHON" ]] && "$VENV_PYTHON" -c "import uvicorn, fastapi" >/dev/null 2>&1; then
    PYTHON_BIN="$VENV_PYTHON"
else
    for candidate in python3 python; do
        if command -v "$candidate" >/dev/null 2>&1 && "$candidate" -c "import uvicorn, fastapi" >/dev/null 2>&1; then
            PYTHON_BIN="$(command -v "$candidate")"
            echo -e "\033[33m[*] Khong tim thay virtualenv tai $ML_DIR/.venv; su dung Python he thong: $PYTHON_BIN\033[0m"
            break
        fi
    done
fi

if [[ -z "$PYTHON_BIN" ]]; then
    echo -e "\033[31m[!] Khong tim thay virtualenv tai: $ML_DIR/.venv va Python he thong thieu uvicorn/fastapi\033[0m"
    echo -e "\033[33m[*] Vui long khoi tao virtualenv truoc khi chay:\033[0m"
    echo "    cd apps/ml"
    echo "    python3 -m venv .venv"
    echo "    source .venv/bin/activate"
    echo "    pip install -r requirements.txt"
    exit 1
fi

echo -e "\033[36m>>> Khoi chay LingoRoad AI/ML Service tai: http://localhost:8001\033[0m"
cd "$ML_DIR"
exec "$PYTHON_BIN" -m uvicorn lingoroad_ml.serving.app:app --host 0.0.0.0 --port 8001 --reload "$@"
