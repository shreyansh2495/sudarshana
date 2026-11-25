#!/usr/bin/env bash
# Starts the server on a spare port, sends one coding prompt, prints the reply, shuts down.
set -euo pipefail

cd "$(dirname "$0")/.."
source ./config.sh

port="${SMOKE_PORT:-18080}"
log="$(mktemp -t on-device-ai-smoke.XXXXXX)"

CTX=4096 PORT="$port" ./scripts/serve.sh >"$log" 2>&1 &
pid=$!
trap 'kill "$pid" 2>/dev/null || true; wait "$pid" 2>/dev/null || true' EXIT

echo "→ Loading model (first load can take a minute)…"
for _ in $(seq 1 180); do
  if curl -sf "http://127.0.0.1:${port}/health" >/dev/null 2>&1; then break; fi
  if ! kill -0 "$pid" 2>/dev/null; then
    echo "✗ Server exited during startup. Log:" >&2; tail -30 "$log" >&2; exit 1
  fi
  sleep 1
done

body='{"model":"'"$MODEL_ALIAS"'","max_tokens":200,"messages":[{"role":"user","content":"Write a Python function is_prime(n). Code only."}]}'
reply="$(curl -sf "http://127.0.0.1:${port}/v1/chat/completions" \
  -H 'Content-Type: application/json' -d "$body")" || {
  echo "✗ Request failed. Log:" >&2; tail -30 "$log" >&2; exit 1
}

echo "$reply" | python3 -c 'import json,sys; print(json.load(sys.stdin)["choices"][0]["message"]["content"])'
echo "✓ Smoke test passed"
