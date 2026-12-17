---
type: Reference
title: Compatibility
description: Supported GHC, PostgreSQL, Hasql, and versioned contract compatibility for pg-migrate v1.
docId: DOC-1
tags: [compatibility, postgresql, ghc, versions]
generated:
  by: human:nadeem
  at: 2026-07-13T20:01:11Z
---

# Compatibility

| Surface | v1 support |
|---------|------------|
| GHC | 9.12.4 project toolchain |
| PostgreSQL | 17 and 18, each tested by the full acceptance matrix |
| Hasql | `>= 1.10 && < 1.11` |
| ephemeral-pg (`pg-migrate-test-support` only) | `>= 0.3.1 && < 0.4` |
| Ledger | schema version 1 |
| Manifest | format version 1 |
| JSON | schema version 1 |

On GHC 9.12, every module using `embedMigrationManifest` must load
`Database.PostgreSQL.Migrate.Embed.RecompilePlugin` with the documented module-local
`OPTIONS_GHC -fplugin=...` pragma. This is the compatibility path for detecting SQL files
added to or removed from a manifest directory without another tracked file changing.

PostgreSQL below 17 and stable majors newer than the tested maximum are rejected. A newer
stable major becomes supported only after its own release-blocking matrix job passes DDL,
protocol, transaction, lock, crash, repair, import, and adapter tests. Removing an
end-of-life major requires a compatibility-table update and at least one minor release of
advance notice.

Package public APIs follow the release policy. PostgreSQL patch releases within a supported
major are expected to remain compatible. Internal modules, test fixtures, and rendered
diagnostic prose are not stable APIs.

The coordinated 1.3.0.0 release uses `>= 1.3 && < 1.4` internal package bounds.
Consumers with `>= 1.2 && < 1.3`, `^>= 1.2.0.0`, or an exact 1.2 pin must opt in
by updating those bounds. The `InvalidSql` pattern remains available for value-level
construction and matching. Code using its promoted data constructor or depending on
the old `Generic` representation of `DefinitionError` needs an update.

The parse-first CLI requires `pg-migrate-cli >= 1.3.0.0`. The `new` command infers a
descriptive filename by default. Pass `--name 0002` to request a numeric basename.
