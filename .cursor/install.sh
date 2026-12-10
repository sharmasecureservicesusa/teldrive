#!/usr/bin/env bash
# Idempotent repository bootstrap for the Teldrive Cloud Agent environment.
# Runs after the repo is checked out. System packages (Go, PostgreSQL 17,
# curl) are provided by the base environment.
#
# Upstream v2 embeds the UI from the in-repo ui/ package (ui/ui.go uses
# //go:embed all:dist) and builds the server from ./cmd/teldrive. The old
# prebuilt teldrive-ui "v1" zip no longer matches this server, so the UI is
# built from source. Go 1.26+ is selected from the toolchain line in go.mod.
set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$REPO_ROOT"

export GOTOOLCHAIN="${GOTOOLCHAIN:-auto}"

echo "==> Downloading Go module dependencies"
go mod download

if ! command -v bun >/dev/null 2>&1; then
  if [ -x "${HOME}/.bun/bin/bun" ]; then
    export PATH="${HOME}/.bun/bin:${PATH}"
  else
    echo "==> Installing bun (required to build the in-repo UI)"
    curl -fsSL https://bun.sh/install | bash
    export PATH="${HOME}/.bun/bin:${PATH}"
  fi
fi

echo "==> Installing UI dependencies"
bun install --frozen-lockfile --cwd ui

echo "==> Building UI bundle into ui/dist"
bun run --cwd ui build
test -f ui/dist/index.html

echo "==> Building teldrive binary"
mkdir -p bin
CGO_ENABLED=0 go build -trimpath -o bin/teldrive ./cmd/teldrive

echo "==> Install complete: $(./bin/teldrive version | tr '\n' ' ')"
