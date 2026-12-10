# Development

This page explains the reasoning behind the repository's configuration: the module list, the
check, currency, the SQL conventions, the tests, and the development stack. The
[README](../README.md#development) lists the tasks.

## Modules

`GO_MODULES` in `mise.toml` lists the module directories, kept in sync with the `go.work`
use-list: `.` is the base module, `postgres` the engine sub-module, and `examples` the module of
scenario examples, whose one scenario, `azureblob`, is the composition proof. Every task that walks the list
requires a `go.mod` in each directory.

## The check

The check is read-only and deterministic, and stops at the first failure before its two context
lints. `mise-tasks/check` runs three step scripts in `scripts/check/`, in order. `go.sh` builds,
vets, formats, fixes, tidies, tests, and lints each module with the workspace off, so each resolves
its own pins; vet, fix, and lint take the `integration` build tag, so the integration tier is held
to them too, while the test gate runs only the unit tier. The build gate writes its output to
`/dev/null`: in `examples`, `./...` matches one `main` package, and a plain `go build` would write
its binary into the module, where the name `azureblob` is already the scenario's directory. Given
gate names, `go.sh` runs only those gates. `sqlint.sh` then runs sqlint with the workspace on: it resolves the modules `sqlint.toml`
names with `go list -m`, which the base module reaches only through the committed `go.work`.
`go list -m` does not download, so the step fetches the engine module first. Last, `lints.sh` runs
lint-context and lint-references, both of them even when the first fails, and fails if either
does; a lint missing from PATH fails the check with a message naming `mise install`.

The agent's tasks wrap the same scripts. `.claude/settings.json` sets `MISE_ENV=agent`, so mise
also reads `mise.agent.toml`, which loads `.agent/mise-tasks/`: `check:go`, `check:sqlint`, and
`check:lints` each run one step, and `test`, `vet`, and `lint` each pass their gate's name to
`go.sh`. A person's `mise tasks` lists none of them, and CI runs `mise run check` without the
profile. The agent keeps its state in `.agent/state/`, which git ignores.

## Currency

`mise run currency` and `mise run upgrade` run `scripts/currency.sh report` and `upgrade`, the
script sqlate and the other Go repositories share, byte-identical. Both scan the mise tools; each
module's `go` directive (against the current Go minor), `toolchain` line, direct requirements,
and the module of each `tool` line, such as `postgres`'s sqlint; the workflows' action pins; the
image lines of the compose files and workflows; and each compose Dockerfile's `FROM` tag.
`report` prints one line for each pin that trails, reads the network, writes nothing, and exits
1 when any it lists is not held. A `toolchain` line always trails, since a module should carry
none. `upgrade` moves every trailing pin but a held one: the mise pins first, so the modules then
move under the Go just pinned; then each module's `go` directive, with no `toolchain` line, and
its direct and tool requirements, with a tidy; then the action pins, image tags, and Dockerfile
pins.

Each line of `mise.toml`'s `HOLDS` is `<item> <pin>: <reason>`, the item named as `report` names
it. `report` shows a held pin with its reason and does not count it as trailing, and `upgrade`
skips it. The hold names the pin it holds, so moving the pin ends the hold.

## SQL conventions

`sqlint.toml` holds the repository's SQL conventions, one file at the root for the base module
and the engine sub-module alike. `engine` names the native forms a standard-tier file may not
use. `[sources]` names the pattern catalogs the statements' includes resolve against: sqlate's
own patterns and the namespace blobfs publishes, a bare directory of pattern files. `[export]`
is what a consumer reads when it names blobfs as a source: the directory its published patterns
live in, registered under the consumer's chosen namespace.

The statements in `data/statements` and `postgres/statements` are named for their operation,
keep the delimiter out of comments and literals, use no native form in a standard-tier file,
and carry the guard protocol's two includes together. The native-forms check keys on each
file's declared tier, so `postgres/statements` keeps it on: a native file there is exempt by
its tier and must carry its port note to compile, and a file there that declared the standard
tier is still held to the standard forms. The published patterns take the same delimiter and
native-form checks. The migrations role has no native-forms check, since the DDL is
PostgreSQL's, the only engine's; each migration holds a single statement.

## The tests

Each package's tests sit in its `test/` directory as an external test package: the root
package's in `test/`, `data`'s in `data/test/`, and `postgres`'s, its integration tier and its
`TestMain` among them, in `postgres/test/`. The shared helpers keep their places: `data/datatest`,
the conformance suite another module runs, and `postgres/internal/dbtest`, the integration tier's
support.

- **The unit tier's scripts.** The `data` package's unit tests run the store over a
  `sqltest` pool that answers each statement from a script, in order. A statement the script
  holds no response for fails the call, and `wantDone` fails a test that leaves a response
  unconsumed or rows open, so a script with no response for a hook's exec proves the hook never
  ran. The protocols' cleanup tests hang the caller up once the script is spent, so whatever
  runs after the last statement runs with the caller's context done.
- **The name fixtures.** The two spellings of one name, composed and decomposed, are built from
  code points so that no editor can normalize the fixtures.
- **The zone.** The `postgres` tests' `TestMain` sets `time.Local` to Europe/London, with
  `time/tzdata` imported so the zone loads on a host without a zone database, so a `File` or
  `Directory` the store returned in `time.Local`, not `time.UTC`, fails the conformance suite's
  checks whatever zone the host runs in.
- **The cost assertions.** `postgres/test/cost_integration_test.go` holds the plan-shape and cost
  regression assertions for the statements the store runs. Each test seeds a fixture in its own
  database, explains a statement as the store composes it with `EXPLAIN (ANALYZE, BUFFERS)`
  through `internal/dbtest`, and asserts a plan shape and a buffer bound, never a time. The
  bounds carry a wide margin over the measured value and sit well below what the guarded
  regression would read. A plan shape is asserted only where the fixture makes the index the
  planner's own choice, and no test disables a plan type.
- **The cost fixtures.** In the listing fixture the big directory holds a tenth of the files,
  so a read of the whole directory is a scan over its own pages and not a sequential scan of the
  table, and its files were inserted first, so they sit on contiguous heap pages. The per-row
  fixture has enough rows that a lookup by primary key or by a unique constraint is the
  planner's choice over a sequential scan on both tables, and a tenth of its files are pending,
  so the stale partial index is not the cheapest path to a row by id.
- **The released migrations.** `postgres/test/golden_test.go` pins every released migration as
  `Migrations` returns it: its name, the sha256 of its up and down texts without their `--|`
  header, which `Transactional` carries, and whether it runs in a transaction. A new migration
  adds a row; a changed row is a breaking change to the schema's version line. The pins start
  at the module's first release, v0.1.0.

## The development stack

`compose.yml` runs PostgreSQL for the metadata and Azurite for the bytes, which the integration
tier and the example run against. Each service builds from `compose/<service>/Dockerfile`,
whose `FROM` line is the service's one pin and which carries its configuration and health
check. Named volumes keep the data across `mise run db:down`; `mise run db:reset` drops them.

- **Ports.** PostgreSQL listens on 5434 by default, so the stack coexists with sqlate's on 5433
  and a service's on 5432; Azurite's blob service listens on 10000. `POSTGRES_PORT` and
  `AZURITE_BLOB_PORT` move them, and the connection settings in `mise.toml`'s `[env]` follow
  the same two variables.
- **Credentials.** The PostgreSQL user, password, and database `app` are development values,
  and the Azurite account and key are the emulator's published development credentials; none
  is a secret.
- **PostgreSQL's health check.** It is healthy once the server accepts TCP connections to the
  `app` database. The probe goes over TCP, not the socket, because the first start's
  initialization runs a temporary server on the socket alone, which would report ready before
  the real server starts.
- **Azurite's health check.** The image defines none and has no curl; its busybox `nc` shows
  the blob listener accepts connections.
- **Azurite's API version check.** The Azure SDK sends an `x-ms-version` that Azurite rejects
  unless the version check is off, so the service runs with `--skipApiVersionCheck`. Its data
  lives in `/data`, the stack's named volume.
