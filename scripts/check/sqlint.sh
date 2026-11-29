#!/usr/bin/env bash
# The check's sqlint step: sqlint holds the repository's SQL files to sqlint.toml under the
# committed go.work, writing nothing.
# See docs/development.md
set -eu
cd "$(dirname "$0")/../.."
unset GOWORK
echo "check: sqlint"
go mod download github.com/standards-lab/sqlate/postgres
go run github.com/standards-lab/sqlate/sqlint/cmd/sqlint .
