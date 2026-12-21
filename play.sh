#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$ROOT_DIR"

GODOT_BIN="${POSKI_GODOT_BIN:-$(command -v godot || echo "$HOME/.local/bin/godot")}"
if [ ! -x "$GODOT_BIN" ]; then
    echo "[POSKI] ERROR: Godot binary not found at $GODOT_BIN" >&2
    exit 1
fi

echo "[POSKI] Launching standalone native Godot 4.8 client ($GODOT_BIN)..."
exec "$GODOT_BIN" --path "$ROOT_DIR/godot_game" "$@"
