#!/usr/bin/env bash
# Usage: scripts/download-model.sh [QUANT]   (default: $QUANT, then Q4_K_M)
# Resumable download with SHA-256 verification. Skips if a verified copy already exists.
set -euo pipefail

cd "$(dirname "$0")/.."
source ./config.sh

quant="${1:-${QUANT:-Q4_K_M}}"
file="$(quant_field "$quant" 2)" || { echo "Unknown quant: $quant" >&2; exit 1; }
sha="$(quant_field "$quant" 3)"
dest="${MODELS_DIR}/${file}"
url="https://huggingface.co/${HF_REPO}/resolve/main/${file}"

mkdir -p "$MODELS_DIR"

verify() { [[ "$(sha256 "$1" | cut -d' ' -f1)" == "$sha" ]]; }

if [[ -f "$dest" ]] && verify "$dest"; then
  echo "✓ $file already present and verified"
else
  echo "→ Downloading $file from $HF_REPO"
  curl -L --fail --progress-bar --retry 5 --retry-delay 5 -C - -o "$dest" "$url"
  echo "→ Verifying checksum"
  if ! verify "$dest"; then
    echo "✗ Checksum mismatch for $dest — deleting it, re-run to download again." >&2
    rm -f "$dest"
    exit 1
  fi
  echo "✓ $file verified"
fi

echo "$quant" > "$STATE_FILE"
