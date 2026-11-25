#!/usr/bin/env bash
# Installs the pinned llama.cpp prebuilt release (config.sh: LLAMA_BUILD) into vendor/llama.cpp.
# No compiler, Homebrew or admin rights needed. Skips if that build is already installed.
set -euo pipefail

cd "$(dirname "$0")/.."
source ./config.sh

platform="$(llama_platform)" || { echo "No prebuilt llama.cpp for $(uname -s)/$(uname -m)." >&2; exit 1; }
sha=""
for a in "${LLAMA_ASSETS[@]}"; do [[ "${a%%|*}" == "$platform" ]] && sha="${a#*|}"; done

stamp="${LLAMA_DIR}/.build"
if [[ -x "${LLAMA_DIR}/llama-server" && "$(cat "$stamp" 2>/dev/null)" == "$LLAMA_BUILD" ]]; then
  echo "✓ llama.cpp ${LLAMA_BUILD} already installed"
  exit 0
fi

asset="llama-${LLAMA_BUILD}-bin-${platform}.tar.gz"
url="https://github.com/ggml-org/llama.cpp/releases/download/${LLAMA_BUILD}/${asset}"
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT

echo "→ Downloading llama.cpp ${LLAMA_BUILD} (${platform})"
curl -L --fail --progress-bar --retry 5 --retry-delay 5 -o "$tmp/$asset" "$url"
[[ "$(sha256 "$tmp/$asset" | cut -d' ' -f1)" == "$sha" ]] || { echo "✗ Checksum mismatch for $asset" >&2; exit 1; }

tar -xzf "$tmp/$asset" -C "$tmp"
src="$(dirname "$(find "$tmp" -type f -name llama-server | head -1)")"
[[ -n "$src" && -x "$src/llama-server" ]] || { echo "✗ llama-server not found in $asset" >&2; exit 1; }

rm -rf "$LLAMA_DIR"
mkdir -p "$(dirname "$LLAMA_DIR")"
mv "$src" "$LLAMA_DIR"
echo "$LLAMA_BUILD" > "$stamp"

"${LLAMA_DIR}/llama-server" --version 2>&1 | grep -m1 version || true
echo "✓ llama.cpp installed to ${LLAMA_DIR}"
