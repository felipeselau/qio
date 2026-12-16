#!/usr/bin/env bash
# App do dono em Flutter web (Chrome) apontando para os emulators locais.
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

exec flutter run -d chrome --web-port "$PORT" \
  --dart-define=USE_EMULATORS=true \
  --dart-define=EMULATOR_HOST="$HOST" \
  "$@"
