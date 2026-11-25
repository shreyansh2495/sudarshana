# sudarshana

On-device AI: a local coding assistant running Mistral's **Ministral 3 14B Instruct (2512)** fully on-device via
**llama.cpp** (Metal GPU on Apple Silicon). Apache 2.0 licensed weights. Nothing leaves your machine.

## Install — one command

```bash
git clone https://github.com/shreyansh2495/sudarshana.git && cd sudarshana && ./setup.sh
```

`setup.sh` is safe to re-run. It:

1. Checks OS, RAM and free disk space.
2. Downloads a pinned, checksum-verified prebuilt `llama.cpp` into `vendor/` (no Homebrew,
   compiler or admin rights needed).
3. Picks the largest model quantization that fits your RAM.
4. Downloads the model from Hugging Face (resumable) and verifies its SHA-256.
5. Runs a smoke test: loads the model and asks it to write a function.

**Requirements:** macOS (Apple Silicon recommended) or Linux (x64/arm64), `git`, `curl`,
16 GB+ RAM, ~10–16 GB free disk.

| RAM | Quantization picked | Download |
| --- | --- | --- |
| 16–23 GB | Q4_K_M | 8.2 GB |
| 24–31 GB | Q5_K_M | 9.6 GB |
| 32 GB+ | Q8_0 | 14.4 GB |

## Use

```bash
./scripts/chat.sh      # or: make chat   — interactive terminal chat
./scripts/serve.sh     # or: make serve  — OpenAI-compatible API at http://127.0.0.1:8080/v1
./scripts/smoke-test.sh  # or: make test — quick end-to-end check
```

Any OpenAI-compatible client (OpenCode, Continue, Cline, your own scripts) can point at
`http://127.0.0.1:8080/v1`, model `ministral-3-14b`, any API key.

```bash
curl http://127.0.0.1:8080/v1/chat/completions -H 'Content-Type: application/json' -d '{
  "model": "ministral-3-14b",
  "messages": [{"role": "user", "content": "Write a TypeScript debounce function."}]
}'
```

## Configuration

All defaults live in [`config.sh`](config.sh). Override any of them per-command:

| Variable | Default | Meaning |
| --- | --- | --- |
| `QUANT` | auto (by RAM) | `Q4_K_M`, `Q5_K_M` or `Q8_0` |
| `CTX` | `16384` | Context length in tokens. Lower it if you see memory pressure. |
| `PORT` / `HOST` | `8080` / `127.0.0.1` | Server address |
| `TEMP` | `0.1` | Sampling temperature (Mistral recommends < 0.1 for coding) |
| `MODEL` | — | Path to any other GGUF file, bypasses `QUANT` |
| `SKIP_TEST` | `0` | `SKIP_TEST=1 ./setup.sh` skips the smoke test |

Examples:

```bash
QUANT=Q5_K_M ./setup.sh        # force a specific quantization
CTX=8192 ./scripts/serve.sh    # smaller context, less memory
```

## Layout

```
setup.sh              one-command installer
config.sh             model list, pinned llama.cpp build + checksums, runtime defaults
scripts/
  install-llama.sh    installs the pinned llama.cpp build into vendor/
  download-model.sh   resumable, checksum-verified download
  chat.sh             terminal chat (llama-cli)
  serve.sh            OpenAI-compatible server (llama-server)
  smoke-test.sh       start server → one request → stop
models/               downloaded weights (gitignored)
vendor/               llama.cpp binaries (gitignored)
```

To upgrade llama.cpp, change `LLAMA_BUILD` in `config.sh`, update the four checksums from that
[release's assets](https://github.com/ggml-org/llama.cpp/releases), and re-run `./setup.sh`.
