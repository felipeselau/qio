#!/usr/bin/env bash
# App do dono em Flutter web apontando para os emulators locais. Usa o device
# web-server: abra http://localhost:$PORT em qualquer navegador (não precisa de Chrome).
# `r` no terminal recompila; depois recarregue a aba.
# Suba os emulators antes, em outro terminal: ops/demo-up.sh (dados demo) ou
# `firebase emulators:start --project demo-qio`.
#
# Uso: ops/dev-web.sh [args extras do flutter run]
#   DEV_WEB_PORT (padrão 5300), EMULATOR_HOST (padrão localhost)
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT/app"

PORT="${DEV_WEB_PORT:-5300}"
HOST="${EMULATOR_HOST:-localhost}"

if ! (exec 3<>"/dev/tcp/127.0.0.1/9099") 2>/dev/null; then
  echo "Auth emulator (9099) não está no ar. Rode ops/demo-up.sh antes." >&2
  exit 1
fi

echo "App em http://localhost:$PORT (recarregue a aba após r/R)."
exec flutter run -d web-server --web-port "$PORT" \
  --dart-define=USE_EMULATORS=true \
  --dart-define=EMULATOR_HOST="$HOST" \
  "$@"
