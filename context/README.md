# blobfs

blobfs maps flat blob objects, which a consumer stores under opaque keys, onto a tree of
directories and file-metadata rows in SQL, one directory at a time. It imports no object store:
it exposes the steps of the two-phase write and the two-phase delete, and it runs both
protocols end to end, and the sweep, through the object put and delete the consumer supplies.

The user guide is the repository's own: `README.md` is the index, and `docs/` holds the
documents it lists in reading order. The library is adjacent to the organization's Go Elemental
standard, and the standard's
[catalog](https://github.com/standards-lab/architecture/blob/main/standards/go-elemental/README.md)
names it as such. This context records only working knowledge the guide and the code do not
express.

## Capability map

- **The root package** (built): the entities, ids, statuses, keys, names, and errors the tree is
  made of ([doc.go](../doc.go)).
- **The persistence package** (built): `data`, the store, the write and delete protocols,
  listings, the sweep, and the standard-tier variant ([doc.go](../data/doc.go)), with its
  conformance suite `data/datatest` ([doc.go](../data/datatest/doc.go)).
- **The PostgreSQL engine** (built): the `postgres` sub-module, its variant, native statements,
  migration set, and integration tier ([doc.go](../postgres/doc.go)).
- **The examples** (built): the `examples` module, whose `azureblob` scenario composes the library
  with `go-storage` ([main.go](../examples/azureblob/main.go)).

## Notes

- `deferred.md`: what the library leaves out on purpose, each with its trigger.
