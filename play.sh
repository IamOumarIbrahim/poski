#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$ROOT_DIR"

echo "[POSKI] Starting Python Voice & 3-Layer Infinite Story Engine sidecar on 127.0.0.1:8765..."
PYTHONPATH="$ROOT_DIR" "$ROOT_DIR/.venv/bin/uvicorn" backend.main:app --host 127.0.0.1 --port 8765 --log-level warning &
BACKEND_PID=$!

cleanup() {
    echo "[POSKI] Shutting down sidecar (PID $BACKEND_PID)..."
    kill "$BACKEND_PID" 2>/dev/null || true
}
trap cleanup EXIT INT TERM

for _ in $(seq 1 30); do
    if curl -sf http://127.0.0.1:8765/api/health >/dev/null 2>&1; then
        echo "[POSKI] Sidecar ready!"
        break
    fi
    sleep 0.25
done

echo "[POSKI] Launching native Godot 4.8 client..."
/home/oumar/.local/bin/godot --path "$ROOT_DIR/godot_game"
