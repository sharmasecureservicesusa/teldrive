#!/usr/bin/env bash
# Runs the Teldrive backend for local development.
#
# Configuration is resolved from environment variables (set them as Cloud Agent
# secrets for real usage) with sensible development fallbacks so the server
# always boots and serves the UI + API. v1 variable names are still accepted
# when the v2 name is unset:
#   TELDRIVE_DATABASE_URL          Postgres DSN     (alias: TELDRIVE_DB_DATA_SOURCE)
#   TELDRIVE_SECURITY_SIGNING_KEY  JWT signing key  (alias: TELDRIVE_JWT_SECRET)
#   TELDRIVE_SECURITY_DATA_KEY     credential key   (generated & cached if unset)
#   TELDRIVE_TELEGRAM_APP_ID       Telegram app id  (alias: TELDRIVE_TG_APP_ID)
#   TELDRIVE_TELEGRAM_APP_HASH     Telegram app hash (alias: TELDRIVE_TG_APP_HASH)
#   TELDRIVE_HTTP_ADDRESS          listen address   (default: 127.0.0.1:$TELDRIVE_SERVER_PORT)
#
# The Telegram client connects lazily (only during an actual login), so
# placeholder credentials are enough to run migrations, serve the UI, and
# exercise the API. Provide real values from https://my.telegram.org to log in.
# Sessions are stored in PostgreSQL; there is no session file flag in v2.
set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$REPO_ROOT"

CONF_DIR="$HOME/.teldrive"
mkdir -p "$CONF_DIR"

# Persist a generated JWT signing key across restarts unless one is supplied.
# The v2 config requires at least 32 characters.
jwt_file="$CONF_DIR/jwt-secret"
if [ -n "${TELDRIVE_SECURITY_SIGNING_KEY:-}" ]; then
  signing_key="$TELDRIVE_SECURITY_SIGNING_KEY"
elif [ -n "${TELDRIVE_JWT_SECRET:-}" ]; then
  signing_key="$TELDRIVE_JWT_SECRET"
elif [ -f "$jwt_file" ]; then
  signing_key="$(cat "$jwt_file")"
else
  signing_key="$(openssl rand -hex 64)"
  printf '%s' "$signing_key" > "$jwt_file"
fi

# Persist the key used to encrypt stored Telegram credentials.
data_key_file="$CONF_DIR/data-key"
if [ -n "${TELDRIVE_SECURITY_DATA_KEY:-}" ]; then
  data_key="$TELDRIVE_SECURITY_DATA_KEY"
elif [ -f "$data_key_file" ]; then
  data_key="$(cat "$data_key_file")"
else
  data_key="$(openssl rand -hex 32)"
  printf '%s' "$data_key" > "$data_key_file"
fi

dsn="${TELDRIVE_DATABASE_URL:-${TELDRIVE_DB_DATA_SOURCE:-postgres://teldrive:secret@127.0.0.1:5432/postgres?sslmode=disable}}"
app_id="${TELDRIVE_TELEGRAM_APP_ID:-${TELDRIVE_TG_APP_ID:-1234567}}"
app_hash="${TELDRIVE_TELEGRAM_APP_HASH:-${TELDRIVE_TG_APP_HASH:-0123456789abcdef0123456789abcdef}}"
address="${TELDRIVE_HTTP_ADDRESS:-127.0.0.1:${TELDRIVE_SERVER_PORT:-8080}}"
port="${address##*:}"
check_host="${address%:*}"
if [ "$check_host" = "0.0.0.0" ] || [ "$check_host" = "::" ]; then
  check_host="127.0.0.1"
fi

if [ ! -x ./bin/teldrive ]; then
  echo "bin/teldrive not found; run .cursor/install.sh first" >&2
  exit 1
fi

# Avoid starting a second instance if the port is already served.
if curl -fsS -o /dev/null "http://${check_host}:${port}/" 2>/dev/null; then
  echo "teldrive already serving on http://${check_host}:${port}; nothing to do"
  exit 0
fi

echo "==> Starting teldrive on http://${address}"
exec ./bin/teldrive run \
  --database-url "$dsn" \
  --security-signing-key "$signing_key" \
  --security-data-key "$data_key" \
  --telegram-app-id "$app_id" \
  --telegram-app-hash "$app_hash" \
  --http-address "$address" \
  --logging-log-level debug \
  --logging-log-format text
