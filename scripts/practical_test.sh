#!/usr/bin/env bash
set -euo pipefail

WORKDIR="${WORKDIR:-/workspace/crawl}"
OLLAMA_PORT="${OLLAMA_PORT:-5000}"
APP_PORT="${APP_PORT:-5001}"
OLLAMA_BASE_URL="http://127.0.0.1:${OLLAMA_PORT}"
MODEL="${OLLAMA_MODEL:-qwen3-vl:4b-instruct}"

log(){ printf '\n[%s] %s\n' "$(date +%H:%M:%S)" "$*"; }

fix_apt_repo_if_needed() {
  if ! command -v apt-get >/dev/null 2>&1; then return; fi
  if apt-get update -y >/dev/null 2>&1; then return; fi
  local bad="/etc/apt/sources.list.d/archive_uri-http_apt_llvm_org_noble_-noble.list"
  if [[ -f "$bad" ]]; then
    log "Broken LLVM apt source detected. Disabling: $bad"
    mv "$bad" "${bad}.disabled"
  fi
  apt-get update -y >/dev/null
}

prepare_python() {
  mkdir -p "$WORKDIR"
  cd "$WORKDIR"
  python3 -m venv .venv
  # shellcheck disable=SC1091
  source .venv/bin/activate
  pip install -U pip >/dev/null
  pip install requests beautifulsoup4 flask pillow >/dev/null
}

ensure_ollama() {
  if command -v ollama >/dev/null 2>&1; then return; fi
  if command -v apt-get >/dev/null 2>&1; then
    fix_apt_repo_if_needed
    apt-get install -y zstd curl >/dev/null
  fi
  curl -fsSL https://ollama.com/install.sh | sh
}

OLLAMA_PID=""
cleanup(){
  if [[ -n "${OLLAMA_PID:-}" ]]; then
    kill "$OLLAMA_PID" >/dev/null 2>&1 || true
  fi
}
trap cleanup EXIT

run_ollama_smoke() {
  log "Starting temporary Ollama server on ${OLLAMA_PORT}"
  env OLLAMA_HOST="127.0.0.1:${OLLAMA_PORT}" ollama serve >"$WORKDIR/ollama_${OLLAMA_PORT}.log" 2>&1 &
  OLLAMA_PID=$!

  for _ in $(seq 1 30); do
    if curl -fsS "$OLLAMA_BASE_URL/api/version" >/dev/null 2>&1; then
      break
    fi
    sleep 1
  done
  curl -fsS "$OLLAMA_BASE_URL/api/version"

  log "Model pull dry-run (may fail in limited environments): $MODEL"
  if ! OLLAMA_HOST="127.0.0.1:${OLLAMA_PORT}" ollama pull "$MODEL"; then
    log "WARN: model pull failed; inspect $WORKDIR/ollama_${OLLAMA_PORT}.log"
  fi
}

main() {
  log "Preparing environment"
  prepare_python
  ensure_ollama
  run_ollama_smoke
  log "Smoke test completed"
}

main "$@"
