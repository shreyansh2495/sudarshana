#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")/.."
source ./config.sh

server="$(llama_bin llama-server)"
model="$(selected_model_path)"
[[ -f "$model" ]] || { echo "Model not found: $model — run ./setup.sh first." >&2; exit 1; }

echo "Serving $model at http://${HOST}:${PORT}/v1 (model: ${MODEL_ALIAS})"
exec "$server" -m "$model" -c "$CTX" -ngl 99 --jinja --temp "$TEMP" \
  --host "$HOST" --port "$PORT" --alias "$MODEL_ALIAS" "$@"
