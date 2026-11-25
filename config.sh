# Shared configuration, sourced by every script in scripts/ and by setup.sh.
# Values here can be overridden by environment variables of the same name.

HF_REPO="${HF_REPO:-mistralai/Ministral-3-14B-Instruct-2512-GGUF}"
MODEL_ALIAS="${MODEL_ALIAS:-ministral-3-14b}"
MODELS_DIR="${MODELS_DIR:-models}"

# Quantizations offered, smallest first: name|file|sha256|bytes|min RAM (GB)
QUANTS=(
  "Q4_K_M|Ministral-3-14B-Instruct-2512-Q4_K_M.gguf|824e0f3373e69b84f2cae46fdcb9bd1ebc6ab3bfc7acc125d818b7b8178cc613|8239593024|16"
  "Q5_K_M|Ministral-3-14B-Instruct-2512-Q5_K_M.gguf|f16fef77021df0d4c22e69140a2038478370492f51867b6237699918ae711000|9621091904|24"
  "Q8_0|Ministral-3-14B-Instruct-2512-Q8_0.gguf|8122acc8df446039d41dd9650dabb024d3c6b8dae6eff336d28ac2bddd3bbc13|14359836224|32"
)

# Pinned llama.cpp prebuilt release, installed into vendor/ by setup.sh.
# To upgrade: bump LLAMA_BUILD and refresh the checksums from the GitHub release assets.
LLAMA_BUILD="${LLAMA_BUILD:-b12721}"
LLAMA_ASSETS=( # platform|sha256
  "macos-arm64|e7556f473f84b03dbca8860b00da3cbc98ea5f54e7d30a4690311c5007c38b2e"
  "macos-x64|ed184480235b79a2a2df7bd513e01c73cfd69ec901ee698bbb0606e2e75d7515"
  "ubuntu-arm64|2c615cee75536574a30002ead85a3a259eac2ed3519d5e22546e61a5a9430c40"
  "ubuntu-x64|ab56524ce899526e51c04e77f089a5792c59282b49736b239900970d3947be47"
)
LLAMA_DIR="vendor/llama.cpp"

CTX="${CTX:-16384}"
PORT="${PORT:-8080}"
HOST="${HOST:-127.0.0.1}"
TEMP="${TEMP:-0.1}"
SYSTEM_PROMPT="${SYSTEM_PROMPT:-You are an expert software engineer. Write correct, concise code and explain briefly.}"

# Writes the chosen quant name to this file so chat/serve know which model to load.
STATE_FILE="${MODELS_DIR}/.selected"

quant_field() { # quant_field <quant-name> <field-index 1..5>
  local q
  for q in "${QUANTS[@]}"; do
    [[ "${q%%|*}" == "$1" ]] && { echo "$q" | cut -d'|' -f"$2"; return 0; }
  done
  return 1
}

sha256() { if command -v sha256sum >/dev/null; then sha256sum "$1"; else shasum -a 256 "$1"; fi; }

llama_platform() {
  case "$(uname -s)-$(uname -m)" in
    Darwin-arm64) echo macos-arm64 ;;
    Darwin-x86_64) echo macos-x64 ;;
    Linux-aarch64 | Linux-arm64) echo ubuntu-arm64 ;;
    Linux-x86_64) echo ubuntu-x64 ;;
    *) return 1 ;;
  esac
}

# Path to a llama.cpp binary: the vendored build if present, otherwise one on PATH.
llama_bin() {
  if [[ -x "${LLAMA_DIR}/$1" ]]; then echo "${LLAMA_DIR}/$1"
  elif command -v "$1" >/dev/null 2>&1; then command -v "$1"
  else echo "llama.cpp ($1) not found — run ./setup.sh first." >&2; return 1
  fi
}

selected_model_path() {
  if [[ -n "${MODEL:-}" ]]; then echo "$MODEL"; return; fi
  local quant="${QUANT:-}"
  [[ -z "$quant" && -f "$STATE_FILE" ]] && quant="$(cat "$STATE_FILE")"
  quant="${quant:-Q4_K_M}"
  echo "${MODELS_DIR}/$(quant_field "$quant" 2)"
}
