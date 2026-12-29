#!/usr/bin/env bash
# Runs the browser preview with the real Qwen model, on this computer only.
# Build first: flutter build web --release --no-web-resources-cdn --dart-define=AI_SERVER=http://127.0.0.1:8091
set -euo pipefail
app="$(cd "$(dirname "$0")/.." && pwd)"
test="$app/../model-test"
trap 'kill $(jobs -p) 2>/dev/null' EXIT
"$test/llama/llama-b13728/llama-server" \
  -m "$test/models/qwen2.5-1.5b-instruct-q4_k_m.gguf" \
  --host 127.0.0.1 --port 8091 -t 8 -np 2 -c 8192 &
python3 -m http.server 8090 --bind 127.0.0.1 --directory "$app/build/web" &
wait -n
