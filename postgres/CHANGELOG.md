# Changelog

All notable changes to the PostgreSQL engine (`github.com/standards-lab/blobfs/postgres`) are
documented here. The format follows [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and the module adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html). This
changelog covers this sub-module only; the base module keeps its own.

## [Unreleased]

## [v0.7.0] - 2026-12-10

### Changed

- **Breaking:** The `blobfs` requirement is v0.9.0, whose conformance suite it runs. Under
  `query.TotalExact`, a page past the last and an empty continued page report the listing's
  total, where they reported `query.NoTotal`, and the suite expects the same total on every page
  of a walk. The base module's v0.9.0 entry describes the change.
- **Breaking:** The `sqlate` requirement is v0.9.0, whose counted page joins the page beside a
  one-row `COUNT(*)` over the filtered rows in place of `COUNT(*) OVER ()`, and reports the total
  on an empty page. It reserves `sqlate_row` beside `sqlate_total`. sqlate's changelog migrates
  each change.
- **Breaking:** The `sqlate/postgres` requirement is v0.10.0, whose counted pages run sqlate
  v0.9.0's counted statement; the dialect's own API is unchanged.
- The `sqlate/sqlint` tool requirement is v0.5.1, and `golang.org/x/text` is v0.45.0.
- The plan test expects the counted page to read the name index under a limit beside one
  aggregate count, with no window; the uncounted pages still carry no window.
- The package's tests, its integration tier and its `TestMain` among them, sit in
  `postgres/test/` as an external test package; `internal/dbtest` keeps its place. No exported API
  changes.
- The engine's migrations and statements are unchanged.

## [v0.6.1] - 2026-11-23

### Changed

- The integration tier's throwaway databases come from `sqlate/postgres/pgtest`, created on the
  server `BLOBFS_DSN` names as `blobfs_test_<hex>` and dropped `WITH (FORCE)` when the test
  ends, in place of the module's own internal helper; the tier's assertions are unchanged. The
  `sqlate/postgres` requirement moves to v0.8.0, which carries `pgtest`.

## [v0.6.0] - 2026-11-12

### Changed

- **Breaking:** The `blobfs` requirement is v0.8.0, whose conformance suite it runs. blobfs
  v0.8.0 configures `package data` with options structs in place of variadic option functions:
  `data.New` takes a `data.Options`, so the engine installs as
  `data.Options{Engine: postgres.Engine}` in place of `data.WithEngine(postgres.Engine)`, and
  the directory, file, and store calls take `data.CreateOptions`, `data.VersionOptions`,
  `data.ListOptions`, `data.CursorPage`, `data.FileSpec`, `data.FileMove`, `data.DirectoryMove`,
  and the protocols' request values. The base module's v0.8.0 entry migrates each. The suite's
  subtests `Deletes/AtVersion` and `Branches/MarkAtVersion` are named `Guarded` and
  `MarkGuarded`.
- **Breaking:** The `sqlate` requirement is v0.7.0, whose `DB.Begin`, `DB.Transact`, and
  `Transact` take a trailing `*sql.TxOptions` in place of variadic `TxOption` values, and whose
  `Beginner` has `DB.Begin`'s new signature. `TxOption`, `Isolation`, and `ReadOnly` are
  removed. sqlate's changelog migrates each. The requirement also pulls sqlate v0.6.0's
  `TryLocker` and v0.6.1's migration-lock fix into an importer's build.
- **Breaking:** The `sqlate/postgres` requirement is v0.7.0, which carries the same sqlate
  requirement; the dialect's own API is unchanged, and v0.6.0 added `Dialect.TryLock`.
- pgx is v5.13.0, and the `sqlate/sqlint` tool v0.4.0, whose findings are unchanged.
- The engine's migrations and statements are unchanged.

## [v0.5.0] - 2026-10-15

### Changed

- **Breaking:** The `blobfs` requirement is v0.7.0, whose conformance suite it runs. The
  suite's Protocols group now covers the `data.OnComplete` and `data.OnDelete` hooks on
  `Store.WriteFile`, `Store.EnsureFile`, and `Store.RemoveFile` against PostgreSQL: that a hook
  runs and its writes commit with the file, that it is skipped where the call does not complete
  or begin the delete itself, and that its error rolls the transaction back. The requirement
  pulls blobfs v0.7.0's breaking change into an importer's build: `Store.RemoveFile` takes a
  trailing `...data.RemoveOption` in place of `...data.VersionOption`, so a call passing no
  option or `data.AtVersion(v)` compiles unchanged, and only a caller spreading a
  `[]data.VersionOption` into it must build a `[]data.RemoveOption` instead.
- The engine's migrations and statements are unchanged.

## [v0.4.0] - 2026-10-09

### Changed

- **Breaking:** The `blobfs` requirement is v0.6.0, whose conformance suite it runs, and the
  `sqlate/postgres` and `sqlate` requirements are v0.5.0, so every `File` and `Directory` read
  through the engine carries its times in `time.UTC`, whatever `time.Local` is. v0.3.0 required
  blobfs v0.3.0, so the requirements pull the breaking changes of blobfs v0.4.0, v0.5.0, and
  v0.6.0 into an importer's build. The `sqlate/sqlint` tool requirement is v0.3.0.
- Under `sqlate/postgres` v0.5.0, a consumer's next locked migration run alters the set's
  history table, `Table`, in place: `applied_at` becomes `timestamp with time zone`, as it does in
  the consumer's own history table. The engine's migrations and statements are unchanged.
- The plan test covers the `create_file` and `create_directory` statements and reads the branch
  roots through `Directories.BranchRoots`, blobfs v0.5.0's name for `Directories.Deleting`. The
  package documentation names every exported identifier.

## [v0.3.0] - 2026-09-29

### Added

- The integration tier runs the conformance suite's Protocols group, which checks the write,
  ensure, remove, purge, and sweep-loop protocols against PostgreSQL in both returning-command
  forms and over both variants.

### Changed

- The scripted test of the hold also scripts the read of the file's directory, which blobfs now
  runs when it refuses a deleting file, to tell the file's own delete from its branch's.
- The module requires `blobfs` v0.3.0, whose protocols and typed deleting refusal it proves, and
  `sqlate` v0.4.1, as the base module does.

## [v0.2.0] - 2026-09-28

The schema for the delete of a branch.

### Added

- Migration 0003, `directory_status`, which adds the column `blobfs_directory.status`, `text
  NOT NULL DEFAULT 'active'`, leaving every existing row active, and the check
  `blobfs_cc_directory_status`, `status IN ('active', 'deleting')`. It also adds two partial
  indexes for the sweep's reads: `blobfs_ix_directory_deleting` on `blobfs_directory (id)` of
  the deleting directories, and `blobfs_ix_file_stale` on `blobfs_file (updated_at, id)` of the
  pending and deleting files. The migration ships its down, which drops each of the four by name
  and re-activates every deleting directory, a branch marked or half swept included, while its
  files stay deleting. The golden test pins both files.
- Migration 0003 runs in one transaction, and neither its index builds nor its check's
  validation is concurrent. The `ALTER TABLE` locks `blobfs_directory` against reads and writes
  while the check reads every row, and each index build locks its table, `blobfs_directory` or
  `blobfs_file`, against writes while it reads every row; each lock lasts until the migration
  commits, a time that grows with the tables. A consumer with large tables applies it in a
  maintenance window.
- The integration tier: the conformance suite's new groups, the directory status check's
  violation, and plan assertions for the reads through the two new indexes.

### Changed

- **Breaking:** the engine runs against blobfs v0.2.0, whose statements read the status column,
  so a consumer applies migration 0003 before it runs the new version; `Up` applies it with the
  rest of the set.
- `resolve_path` returns the directory's status with its other columns, as
  `blobfs.directory_columns` now lists them.
- **Breaking:** `Engine` takes its baseline as a `data.Variant`, as blobfs v0.2.0's
  `data.Engine` declares.
- **Breaking:** `Variant` is unexported. `Engine` returns the variant as a `data.Variant`, which
  lists and verifies its own statements through `Statements` and `Verify`.
- **Breaking:** `lock_file` takes a nullable `version`, which `data.AtVersion` binds and which
  guards nothing when NULL, and `lock_file_at_version` is folded into it: the variant's
  inventory no longer lists it.

Requires `github.com/standards-lab/blobfs v0.2.0` and `github.com/standards-lab/sqlate v0.4.0`.

## [v0.1.0] - 2026-09-24

The first release of the PostgreSQL engine.

### Added

- `Engine`, the `data.Engine` a consumer installs with `data.WithEngine`, and `Variant`, which
  embeds the store's baseline and overrides its three variation points: the tree lock, a
  transaction-scoped advisory lock under `TreeLockKey`, derived from `TreeLockName`; path
  resolution in one recursive statement for any depth; and the file hold, a
  `SELECT ... FOR NO KEY UPDATE` that takes the row lock a delete waits on without writing a row
  version. The variant's statements join the store's inventory and its `Verify`.
- `Migrations`, blobfs's schema as a `migrate.Set` named `Source` (`blobfs`) with the history
  table `Table` (`blobfs_schema_version`): the directory migration, which seeds the root, and
  the file migration.
- The integration tier: the conformance suite over the baseline and the engine's variant under
  both forms of the returning commands, the single-statement form and the fallback; the
  constraints and the migration set against a live PostgreSQL; the hold writing no row version
  while it still makes a delete wait; opposing directory moves at repeatable read refused
  without a cycle; and plan-shape and buffer-bound assertions for the listings, the tree walks,
  and the protocol steps.

Requires `github.com/standards-lab/blobfs v0.1.0` and `github.com/standards-lab/sqlate v0.4.0`.

[Unreleased]: https://github.com/standards-lab/blobfs/compare/postgres/v0.7.0...HEAD
[v0.7.0]: https://github.com/standards-lab/blobfs/releases/tag/postgres/v0.7.0
[v0.6.1]: https://github.com/standards-lab/blobfs/releases/tag/postgres/v0.6.1
[v0.6.0]: https://github.com/standards-lab/blobfs/releases/tag/postgres/v0.6.0
[v0.5.0]: https://github.com/standards-lab/blobfs/releases/tag/postgres/v0.5.0
[v0.4.0]: https://github.com/standards-lab/blobfs/releases/tag/postgres/v0.4.0
[v0.3.0]: https://github.com/standards-lab/blobfs/releases/tag/postgres/v0.3.0
[v0.2.0]: https://github.com/standards-lab/blobfs/releases/tag/postgres/v0.2.0
[v0.1.0]: https://github.com/standards-lab/blobfs/releases/tag/postgres/v0.1.0
