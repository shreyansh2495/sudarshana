#!/usr/bin/env bash
# One-command setup: ./setup.sh
#   - checks OS, RAM and disk space
#   - installs a pinned, checksum-verified llama.cpp build into vendor/ (no Homebrew/compiler)
#   - picks the best model quantization for this machine's RAM (override with QUANT=...)
#   - downloads + verifies the model, then runs a smoke test (skip with SKIP_TEST=1)
set -euo pipefail

cd "$(dirname "$0")"
source ./config.sh

info() { printf '\033[1;34m→\033[0m %s\n' "$*"; }
ok()   { printf '\033[1;32m✓\033[0m %s\n' "$*"; }
warn() { printf '\033[1;33m!\033[0m %s\n' "$*"; }
die()  { printf '\033[1;31m✗\033[0m %s\n' "$*" >&2; exit 1; }

# --- 1. Platform -------------------------------------------------------------
os="$(uname -s)"; arch="$(uname -m)"
case "$os" in
  Darwin)
    ram_gb=$(( $(sysctl -n hw.memsize) / 1024 / 1024 / 1024 ))
    [[ "$arch" == "arm64" ]] || warn "Intel Mac detected: no Metal GPU offload, expect slow generation."
    ;;
  Linux)
    ram_gb=$(( $(awk '/MemTotal/ {print $2}' /proc/meminfo) / 1024 / 1024 ))
    ;;
  *) die "Unsupported OS: $os (macOS or Linux required)" ;;
esac
ok "Platform: $os/$arch, ${ram_gb} GB RAM"

# --- 2. Dependencies ---------------------------------------------------------
command -v curl >/dev/null || die "curl is required"
command -v tar >/dev/null || die "tar is required"
command -v sha256sum >/dev/null || command -v shasum >/dev/null || die "sha256sum or shasum is required"
./scripts/install-llama.sh

# --- 3. Choose quantization --------------------------------------------------
if [[ -z "${QUANT:-}" ]]; then
  QUANT=""
  for q in "${QUANTS[@]}"; do
    name="${q%%|*}"; min_ram="$(echo "$q" | cut -d'|' -f5)"
    (( ram_gb >= min_ram )) && QUANT="$name"
  done
  if [[ -z "$QUANT" ]]; then
    QUANT="Q4_K_M"
    warn "Less than 16 GB RAM: the model may not fit. Trying $QUANT with a small context (CTX=4096)."
  fi
fi
file="$(quant_field "$QUANT" 2)" || die "Unknown QUANT=$QUANT"
bytes="$(quant_field "$QUANT" 4)"
ok "Selected model: $file"

# --- 4. Disk space -----------------------------------------------------------
mkdir -p "$MODELS_DIR"
existing=0; [[ -f "$MODELS_DIR/$file" ]] && existing=$(wc -c <"$MODELS_DIR/$file")
need_gb=$(( (bytes - existing) / 1024 / 1024 / 1024 + 2 ))
free_gb=$(( $(df -k "$MODELS_DIR" | awk 'NR==2 {print $4}') / 1024 / 1024 ))
(( free_gb >= need_gb )) || die "Need ~${need_gb} GB free disk, only ${free_gb} GB available."
ok "Disk: ${free_gb} GB free"

# --- 5. Model ----------------------------------------------------------------
./scripts/download-model.sh "$QUANT"

# --- 6. Smoke test -----------------------------------------------------------
if [[ "${SKIP_TEST:-0}" != "1" ]]; then
  info "Running smoke test"
  ./scripts/smoke-test.sh
fi

cat <<EOF

$(ok "Setup complete")

  Chat in the terminal:   ./scripts/chat.sh
  OpenAI-compatible API:  ./scripts/serve.sh   →  http://${HOST}:${PORT}/v1  (model: ${MODEL_ALIAS})

EOF
