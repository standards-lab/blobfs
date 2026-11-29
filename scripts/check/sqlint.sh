#!/usr/bin/env bash
# The check's sqlint step: sqlint holds the repository's SQL files to sqlint.toml under the
# committed go.work, through which it resolves the modules sqlint.toml names, writing nothing. It
# downloads the engine module first, which go list -m does not.
# See docs/development.md
set -eu
cd "$(dirname "$0")/../.."
unset GOWORK
echo "check: sqlint"
go mod download github.com/standards-lab/sqlate/postgres
go run github.com/standards-lab/sqlate/sqlint/cmd/sqlint .
