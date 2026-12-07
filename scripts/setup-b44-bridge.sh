#!/usr/bin/env bash
set -euo pipefail

TOKEN="${1:-${B44_TOKEN:-}}"

printf '=== [1/4] SECURING WAKE LOCK & CREDENTIALS ===\n'
termux-wake-lock || true

touch ~/.bashrc
chmod 600 ~/.bashrc
grep -v '^export B44_TOKEN=' ~/.bashrc | grep -v '^export LLAMA_ARG_PORT=' > ~/.bashrc.tmp || true
{
  cat ~/.bashrc.tmp
  printf 'export B44_TOKEN=%q\n' "$TOKEN"
  printf 'export LLAMA_ARG_PORT=8080\n'
} > ~/.bashrc
rm -f ~/.bashrc.tmp
chmod 600 ~/.bashrc
export B44_TOKEN="$TOKEN"
export LLAMA_ARG_PORT=8080
printf 'Saved B44_TOKEN (length %d) and LLAMA_ARG_PORT=8080 to ~/.bashrc\n\n' "${#B44_TOKEN}"

printf '=== [2/4] WRITING STREAMING BRIDGE SCRIPT ===\n'
cat <<'PYEOF' > ~/b44-local-bridge.py
#!/usr/bin/env python3
import json
import os
import sys
import urllib.error
import urllib.request

DEFAULT_TOKEN = os.environ.get("B44_TOKEN", "")
LOCAL_LLM_URL = "http://127.0.0.1:8080/v1/chat/completions"
BASE44_SKILLS_URL = "https://app.base44.com/api/workspace/skills"


def log_block(title: str, body: str) -> None:
    sys.stderr.write(f"\n--- {title} ---\n{body}\n")
    sys.stderr.flush()


def fetch_base44_skills(token: str) -> str:
    masked = token[:8] + "..." + token[-4:] if len(token) > 12 else "***"
    log_block(
        "OUTBOUND GET -> REMOTE WORKSPACE",
        f"GET {BASE44_SKILLS_URL}\nAuthorization: Bearer {masked}\nAccept: application/json",
    )
    req = urllib.request.Request(
        BASE44_SKILLS_URL,
        headers={
            "Authorization": f"Bearer {token}",
            "Accept": "application/json",
        },
        method="GET",
    )
    with urllib.request.urlopen(req, timeout=20) as resp:
        raw_body = resp.read().decode("utf-8", errors="replace")
        log_block(
            f"INBOUND RESPONSE <- HTTP {resp.status}",
            raw_body[:2000] + ("\n...[truncated]" if len(raw_body) > 2000 else ""),
        )
        return raw_body


def stream_local_llm(prompt_text: str, system_instruction: str) -> int:
    payload = {
        "model": "local-model",
        "temperature": 0.2,
        "top_p": 0.1,
        "max_tokens": 512,
        "stream": True,
        "messages": [
            {"role": "system", "content": system_instruction},
            {"role": "user", "content": prompt_text},
        ],
    }
    encoded = json.dumps(payload, indent=2)
    log_block("OUTBOUND POST -> 127.0.0.1:8080", encoded)
    log_block("LIVE MODEL GENERATION STREAM", "")

    req = urllib.request.Request(
        LOCAL_LLM_URL,
        data=encoded.encode("utf-8"),
        headers={
            "Content-Type": "application/json",
            "Accept": "text/event-stream",
        },
        method="POST",
    )
    token_chunks = 0
    with urllib.request.urlopen(req, timeout=180) as resp:
        for raw_line in resp:
            line = raw_line.decode("utf-8", errors="replace").strip()
            if not line or not line.startswith("data:"):
                continue
            data_part = line[5:].strip()
            if data_part == "[DONE]":
                break
            try:
                event = json.loads(data_part)
            except json.JSONDecodeError:
                continue
            choices = event.get("choices") or []
            if choices and isinstance(choices[0], dict):
                delta = choices[0].get("delta") or {}
                piece = delta.get("content")
                if piece:
                    token_chunks += 1
                    sys.stdout.write(piece)
                    sys.stdout.flush()

    sys.stdout.write("\n")
    sys.stdout.flush()
    log_block("STREAM COMPLETE", f"Displayed {token_chunks} streamed chunks from 127.0.0.1:8080.")
    return 0


def main() -> int:
    token = (os.environ.get("B44_TOKEN") or DEFAULT_TOKEN).strip()
    args = sys.argv[1:]
    use_remote = False
    if "--remote" in args:
        use_remote = True
        args = [a for a in args if a != "--remote"]

    if args:
        source_text = " ".join(args).strip()
    elif not sys.stdin.isatty():
        source_text = sys.stdin.read().strip()
    else:
        source_text = ""

    try:
        if use_remote:
            if not token:
                sys.stderr.write("Missing B44_TOKEN value.\n")
                return 1
            source_text = fetch_base44_skills(token)
        elif not source_text:
            source_text = (
                "Build a pure HTML and CSS prototype with zero JavaScript "
                "that maps Unicode character code points into structured markup."
            )
            log_block("DEFAULT LOCAL INPUT TEXT", source_text)
        else:
            log_block("LOCAL INPUT TEXT", source_text)

        instruction = (
            "Rewrite any source code or instructions cleanly into pure HTML/CSS "
            "markup with zero JavaScript and no extra commentary."
        )
        return stream_local_llm(source_text, instruction)
    except urllib.error.HTTPError as exc:
        detail = exc.read().decode("utf-8", errors="replace")
        log_block(f"HTTP ERROR {exc.code}", detail)
        return 1
    except urllib.error.URLError as exc:
        log_block("CONNECTION ERROR", str(exc.reason))
        return 1


if __name__ == "__main__":
    raise SystemExit(main())
PYEOF
chmod 700 ~/b44-local-bridge.py
printf 'Written ~/b44-local-bridge.py (mode 700)\n\n'

printf '=== [3/4] STARTING / VERIFYING 127.0.0.1:8080 ===\n'
if curl -sf http://127.0.0.1:8080/health >/dev/null 2>&1; then
  printf 'Health check OK: %s\n\n' "$(curl -s http://127.0.0.1:8080/health)"
else
  MODEL_PATH="$(find ~ -maxdepth 4 -type f -name '*.gguf' 2>/dev/null | head -n 1 || true)"
  SERVER_BIN="$(command -v llama-server || find ~ -maxdepth 4 -type f -name 'llama-server' -perm -111 2>/dev/null | head -n 1 || true)"
  if [ -n "$SERVER_BIN" ] && [ -n "$MODEL_PATH" ]; then
    printf 'Launching: %s -m %s --host 127.0.0.1 --port 8080 -t 4 -c 2048\n' "$SERVER_BIN" "$MODEL_PATH"
    nohup "$SERVER_BIN" -m "$MODEL_PATH" --host 127.0.0.1 --port 8080 -t 4 -c 2048 > ~/llama-server.log 2>&1 &
    READY=0
    for i in $(seq 1 30); do
      if curl -sf http://127.0.0.1:8080/health >/dev/null 2>&1; then
        READY=1
        printf 'Health check OK after %ss: %s\n\n' "$i" "$(curl -s http://127.0.0.1:8080/health)"
        break
      fi
      printf 'Polling /health (%ss/30s)...\n' "$i"
      sleep 1
    done
    if [ "$READY" -eq 0 ]; then
      printf 'Server did not become healthy within 30s. Last log lines:\n' >&2
      tail -n 15 ~/llama-server.log >&2 || true
      exit 1
    fi
  else
    printf 'Warning: llama-server or .gguf model not found automatically; ensure 127.0.0.1:8080 is running.\n\n' >&2
  fi
fi

printf '=== [4/4] EXECUTING LIVE LOCAL STREAMING PASS ===\n'
python3 ~/b44-local-bridge.py
