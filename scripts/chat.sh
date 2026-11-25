#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")/.."
source ./config.sh

cli="$(llama_bin llama-cli)"
model="$(selected_model_path)"
[[ -f "$model" ]] || { echo "Model not found: $model — run ./setup.sh first." >&2; exit 1; }

exec "$cli" -m "$model" -c "$CTX" -ngl 99 --jinja --temp "$TEMP" -sys "$SYSTEM_PROMPT" "$@"
