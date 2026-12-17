---
type: Improvement Request
title: Name new migrations from their description and survive an unfinished one
description: >-
  `new` without `--name` creates a bare NNNN.sql, the comment-only file it writes then fails
  plan resolution as InvalidSql EmptySql without naming the file, and the parser's unused plan
  argument leads applications to resolve their plan before parsing, so even `--help` stops
  working until the SQL is written.
generated:
  by: "claude-code/claude-opus-5-5"
  at: "2026-12-17T13:34:44Z"
requestId: IR-1
status: proposed
origin: mori://shinzui/mondo
---

# Improvement Request: Name New Migrations from Their Description and Survive an Unfinished One

## Status

Proposed. Raised from Mondo's friction entry
`mori://shinzui/mondo/okf/friction-log/concepts/FRIC-7`. Mondo now works around all three parts
locally (its `just new-migration` derives `--name`, and its migrate executable parses before
resolving Mondo's own component), so nothing downstream is blocked.

## Context

The authoring workflow in pg-migrate 1.2.0.0 is: run `new`, write the SQL, rebuild, run `check`
or `up`. Three things in it cost an application time.

1. **The inferred name drops the description.** `automaticMigrationName` in
   `pg-migrate-embed/src/Database/PostgreSQL/Migrate/Embed/Authoring.hs` renders only the
   zero-padded number, so `new --description "Add account status"` creates `0002.sql`. The
   manifest-authoring guide documents this and offers `--name 0002-add-account-status`, but then
   the caller must compute the next number themselves, which is the work the inference exists to
   do. Every existing manifest in the ecosystem uses `NNNN-slug.sql`, so the inferred name is
   almost never the one kept.

2. **Invalid embedded SQL is reported without its file.** `new` writes `-- <description>\n\n`.
   Once an application rebuilds (the `RecompilePlugin` picks up the new manifest entry
   automatically), `migrationComponentFromEmbeddedSql` rejects it through `sqlMigration`, whose
   `InvalidSql !SqlError` carries no migration name. Mondo saw only:

   ```text
   user error (InvalidSql EmptySql)
   ```

   With twenty migrations in the manifest, nothing in that message says which one.

3. **The parser takes a plan it never reads.** `migrationCommandParser :: MigrationPlan -> Parser
   MigrationCommand` ignores its argument, and `CliEnvironment` holds the plan strictly, so the
   natural `main` resolves the full plan first. An application wired that way cannot run
   `--help`, `new --help`, or a second `new` while any migration is unfinished, although none of
   those reads the plan.

## Requested Change

1. When `--name` is absent, infer `NNNN-<slug>.sql`, where the slug is the description lowercased
   with each run of non-alphanumeric characters replaced by one `-` and leading and trailing `-`
   trimmed. Keep the bare `NNNN.sql` only when the slug would be empty. `--name` still wins.
   This changes documented behavior, so it needs a version bump and a note in the guide.
2. Make the invalid-SQL error name the migration: either carry the local name in
   `InvalidSql` (or a wrapping constructor) from `migrationComponentFromEmbeddedSql`, or wrap
   per-entry failures with the component and file. A `Show` or rendered form should read
   like `mondo/0016-add-public-access: InvalidSql EmptySql`.
3. Drop the plan argument from `migrationCommandParser`, or keep it and document in
   `docs/user/cli-integration.md` that an application should parse first and resolve its plan
   only for commands that read it. Let `new` run without a resolved application plan, for
   example by dispatching it through a function that takes no `CliEnvironment`.

## Acceptance

1. `new --manifest m --description "Add account status"` over `0001-create-accounts.sql`
   creates `0002-add-account-status.sql` and appends it to the manifest atomically; the existing
   explicit-name, collision, and invalid-description tests still pass.
2. A component built from an embedded entry holding only a comment fails with an error whose
   rendered form names that entry.
3. An application `main` written as the integration guide shows still answers `--help` and runs
   `new` while one manifest entry holds only its description comment.
4. The release notes name the changed inferred-name behavior and any parser signature change.

## Requested Deliverables

- Slugged name inference in `pg-migrate-embed`, with unit tests.
- Named invalid-SQL errors in `pg-migrate`, with a test over a comment-only embedded entry.
- The parser or handler change in `pg-migrate-cli`, its golden help output, and the updated CLI
  integration and manifest-authoring guides.
- A tagged release whose bounds admit the current pg-migrate 1.2 consumers.
