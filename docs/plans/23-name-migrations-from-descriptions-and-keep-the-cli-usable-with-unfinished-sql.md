---
id: 23
slug: name-migrations-from-descriptions-and-keep-the-cli-usable-with-unfinished-sql
title: "Name migrations from descriptions and keep the CLI usable with unfinished SQL"
kind: exec-plan
created_at: 2026-12-17T13:47:41Z
intention: "intention_01ma2429jfe7saxgc9tpa0aga9"
provenance:
  created_by:
    model: "gpt-6.3-astra"
    harness: "codex-cli"
    at: 2026-12-17T13:47:41Z
  revisions:
    - model: "gpt-6.2-sol"
      harness: "codex-cli"
      at: 2026-12-17T14:01:11Z
      mode: "implement"
      note: "Implemented descriptive names, located SQL errors, deferred CLI startup, and prepared the coordinated release."
---

# Name migrations from descriptions and keep the CLI usable with unfinished SQL

This ExecPlan is a living document. The sections Progress, Surprises & Discoveries,
Decision Log, and Outcomes & Retrospective must be kept up to date as work proceeds.
If durable project context changes, update or create ADRs in docs/adr/ in the same change.
Record friction met while implementing in the friction-log bundle as it occurs (see agents/skills/exec-plan/FRICTION.md).


## Purpose / Big Picture

An author starting with `0001-create-accounts.sql` should be able to describe the next change as
“Add account status” and get `0002-add-account-status.sql` in one invocation. After rebuilding with
only the generated comment in that file, the author can still read help, check the manifest and
create another migration. Asking for the actual migration plan must still fail, now with the
component and offending migration in the message. The rebuilt example in Concrete Steps demonstrates
both paths without connecting to PostgreSQL.


## Progress

- [x] 2026-12-17. Embedded SQL errors identify the first failing entry. Core and embed tests
      passed, including an exhaustive public match through `DefinitionError(..)`.
- [x] 2026-12-17. The CLI infers descriptive filenames and preserves exclusive creation and
      explicit names. The embed and CLI suites passed, including rename failure and JSON output.
- [x] 2026-12-17. The rebuilt example and guides use deferred startup. With `DATABASE_URL` unset,
      both help commands, `check` and a second `new` succeeded. `plan` identified the unfinished
      entry. After filling in both files and rebuilding, `list` showed them in order. The parser,
      handler, help golden and embedding recompilation suites passed.
- [x] 2026-12-17. Verified and published the coordinated 1.3.0.0 package set on Hackage
      and GitHub. The annotated tag points to `bf470665555a1360ca222b016dfe502ea1bdf969`.
      The 1.2.1.0 candidate passed validation and remains an unpublished local tag.


## Surprises & Discoveries


## Decision Log

On 2026-12-17, choose additive entry points for parsing, dispatch and naming. Existing 1.2
applications can keep their parser calls and raw SQL authoring APIs. Applications must adopt the new
startup order to gain access to help and authoring during a definition failure. Preserve the
one-argument `InvalidSql` interface because changing the constructor or adding an uncovered case
would break existing matches.

On 2026-12-17, interpret alphanumeric for inferred identifiers as ASCII letters and digits. The core
rejects other characters and names longer than 200 bytes. Limit only the derived suffix to the
available space. Preserve the description in the SQL and keep the identifier rules for all existing
migrations.

On 2026-12-17, target 1.2.1.0 as a coordinated release within the requested consumer range. Treat
the filename default as an explicit authoring behavior change and document the override. The
manifest grammar and previously created files remain unchanged. Verify compatibility before tagging,
including the public error interface and the actual version ranges below.

On 2026-12-17, supersede the 1.2.1.0 candidate with 1.3.0.0. The public consumer test
compiled exhaustive value-level matches and construction through `DefinitionError(..)`.
Replacing a data constructor with a pattern synonym still breaks code using the promoted
constructor or the derived `Generic` representation. The coordinated 1.3 series matches the
release policy for this API break and requires downstream consumers to opt in through new bounds.
The local 1.2.1.0 tag remains available as an unpublished record of the superseded candidate.



## Outcomes & Retrospective

The updated example can create `0002-add-account-status.sql` and then
`0003-add-profile.sql` while its embedded SQL is unfinished. Completing both files and
rebuilding restores plan-dependent commands. [ADR-1](../adr/1-defer-migration-cli-environment-construction.md)
records how the CLI defers plan evaluation and connection settings.

The release checks passed for 1.2.1.0, including the original example build, strict
documentation validation, Haddocks, source distributions, and the positive and injected
production closure checks. PostgreSQL 17 and 18 each passed all 15 acceptance groups
and the unpacked source-distribution tests. The [release checklist](../release-checklist.md)
records the checks and version bounds.

The superseded candidate is `954ddb6898646ae275bcd98845362028895614b6`, tagged locally
as `v1.2.1.0`. The release operator approved preparing and publishing 1.3.0.0.
The new candidate passed package and documentation checks, the draft migration workflow,
and the original example build with updated bounds. PostgreSQL 17 and 18 both passed the
15 acceptance groups and the unpacked source distribution suites at 1.3.0.0.
All six Hackage downloads matched the tested archives. The
[GitHub release](https://github.com/shinzui/pg-migrate/releases/tag/v1.3.0.0) includes
the upgrade notes and version-specific Hackage links.


## Context and Orientation

[IR-1](../improvement-requests/name-new-migrations-from-their-description-and-survive-an-unfinished-one.md)
records the failure originally reported in `mori://shinzui/mondo/okf/friction-log/concepts/FRIC-7`.
There was no relevant architecture decision record at planning time.
[ADR-1](../adr/1-defer-migration-cli-environment-construction.md) records the resulting
startup contract and the division of responsibilities between the application, CLI and
embed library. This is a standalone plan.

A manifest lists one SQL filename per line in execution order. A component groups those migrations
under a name such as `accounts`. A migration plan combines components and their dependencies. In
`pg-migrate-embed/src/Database/PostgreSQL/Migrate/Embed/Manifest.hs`, `embedMigrationManifest` runs
at compile time, checks membership and embeds the exact file bytes. The compiler plugin in
`examples/basic/app/Main.hs` repeats this check on rebuild. A comment-only file passes this step. At
runtime, `migrationComponentFromEmbeddedSql` in
`pg-migrate/src/Database/PostgreSQL/Migrate/Definition.hs` strips each `.sql` suffix and calls
`sqlMigration`. Validation rejects a comment with no statement as `InvalidSql EmptySql`, losing the
entry name. Keep the SQL rules from
[plan 21](21-harden-sql-validation-against-bom-misplaced-directives-and-wrong-diagnostics.md)
intact.

In `pg-migrate-embed/src/Database/PostgreSQL/Migrate/Embed/Authoring.hs`, `NewMigrationOptions`
contains a path, optional explicit name and arbitrary initial bytes. Only the CLI knows the
description.
[Plan 20](20-fix-embed-authoring-numbering-recompilation-tracking-and-byte-embedding.md) requires
that inferred names retain a leading zero and that the next invocation can parse them. The helper
creates the file exclusively, then replaces the manifest by renaming a temporary file. Only that
replacement is atomic. Multiple simultaneous authors remain unsupported.

The application owns the executable. Today `examples/basic/app/Main.hs` forces `examplePlan` before
parsing and reads `DATABASE_URL` before dispatch. The parser ignores its plan argument. The CLI
environment requires an evaluated plan, but the handlers for `New` and `Check` only operate on
files. [Plan 17](17-fix-cli-runner-option-overrides-and-authoring-input-safety.md) protects both
parsed and directly constructed commands against control characters in descriptions. Keep those
checks at both boundaries.


## Plan of Work

### 1. Identify the failing embedded migration

Start with a public consumer test in `pg-migrate/test/unit/Test/Definition.hs`. Construct an
accounts component from a valid first entry followed by
`("0002-add-account-status.sql", "-- Add account status\n\n")`. Match the failure as
`InvalidSql EmptySql` and check the rendered error against the diagnostic below. The old
implementation fails the rendering assertion. Also check a prohibited transaction command, a missing
suffix, an invalid local identifier and the unchanged direct `sqlMigration` path.

In `pg-migrate/src/Database/PostgreSQL/Migrate/Definition.hs`, attach component input and
suffix-stripped name only when the per-entry call returns `InvalidSql`. Retain the underlying
`SqlError`, validation order and first-failure behavior. Use a private representation with an
optional location. Enable `PatternSynonyms` in the defining module. Implement `InvalidSql` as a
bidirectional pattern synonym, a Haskell name that still constructs an unlocated error and matches
either form with one argument. Bundle it with the exported `DefinitionError` type through
`pg-migrate/src/Database/PostgreSQL/Migrate.hs` so `DefinitionError(..)` brings it into scope. Hide
the representation, preserve the other constructors and selectors and declare the complete public
set of patterns with a `COMPLETE` pragma so exhaustive matches remain exhaustive. Keep equality
based on the original cause for SQL errors and retain the existing `Generic` instance for callers
using generic programming. Make `show` include the location when present without including the SQL
bytes. Preserve existing rendering for unlocated failures.

Exercise this compatibility boundary immediately in `pg-migrate/test/unit/Test/PublicApi.hs` through
an explicit public import of `DefinitionError(..)`. Compile construction, pattern matching and an
exhaustive case with incomplete-pattern warnings promoted to errors. Keep the existing equality
check in `pg-migrate-embed/test/unit/Test/Component.hs` and add a check that its `BEGIN` diagnostic
identifies `example-component/0001-invalid`. Run the first two suites in Concrete Steps. Success
means old callers can still extract the structured cause and a user can locate the second file from
the error alone.

### 2. Carry the description into automatic naming

In `pg-migrate-embed/src/Database/PostgreSQL/Migrate/Embed/Authoring.hs`, add an optional naming
hint to the opaque options. Leave `newMigrationOptions` defaulting to no hint. Export
`withMigrationDescription` through `pg-migrate-embed/src/Database/PostgreSQL/Migrate/Embed.hs`. It
supplies text for naming only. Never infer a description by decoding arbitrary initial SQL. In
`pg-migrate-cli/src/Database/PostgreSQL/Migrate/CLI/Handler.hs`, have `runNew` apply the hint from
the validated description and keep encoding the original comment as UTF-8.

Keep the explicit branch first in `chooseMigrationName`. For automatic names, retain the checks in
`numericPrefix`, `automaticMigrationName` and `renderNextMigrationName` for a common width, largest
prefix plus one, and exhaustion when padding would disappear. Build a slug, meaning the lowercase
filename fragment after the number, by splitting on runs outside `A-Z`, `a-z` and `0-9`, discarding
empty parts, lowercasing and joining with one hyphen. Reserve the number width and one separator
from the 200-byte basename budget, clip the ASCII slug to the remainder and remove any trailing
hyphen. Omit the separator for an empty result. If the number itself exceeds the limit, return
`ExplicitMigrationNameRequired` before creating anything. Check the complete filename with
`validateManifestEntry` and use the existing `createAndAppend` path unchanged.

Extend `pg-migrate-embed/test/unit/Test/Authoring.hs` with two successive inferred names, mixed
punctuation and case, numbers, separators at both ends, non-ASCII text, an empty slug, clipping at a
separator, and explicit overrides with and without the extension. For a next number of `0002`,
expect `0002-add-v2-api.sql` from `...Add__V2 / API!` and `0002.sql` from `!!!` or `東京`. Retain
raw-byte callers' bare names, irregular-prefix rejection, exhaustion at `09` and `0999`, collisions,
cleanup on rename failure and detection of a lost manifest update. Exercise a failed rename with a
slug and verify the old manifest bytes and absence of the new file.

Update `testNew` in `pg-migrate-cli/test/unit/Test/Handler.hs` to assert the returned path, rendered
output, exact comment and manifest for the accounts example. Test the JSON path and explicit
override. For a rejected multiline description compare the entire directory listing and manifest
bytes before and after. Checking only for the old numeric filename would miss a stray slugged file.
Run the embed and CLI unit suites. The old CLI produces `0002.sql` on the new test, and the updated
one produces the expected descriptive name.

### 3. Parse first and defer the application environment

In `pg-migrate-cli/src/Database/PostgreSQL/Migrate/CLI/Parser.hs`, move the parser body to
`migrationCommandParserWithoutPlan`. Retain `migrationCommandParser _` as a forwarding function with
its original signature. Explain inferred names and the explicit override in the `new` option help.
In `pg-migrate-cli/src/Database/PostgreSQL/Migrate/CLI/Handler.hs`, add `runMigrationCommandWith`
taking an unevaluated IO action to build the environment. Dispatch `Check` and `New` directly.
Execute the action once in each remaining branch and reuse the existing handlers. Define the old
dispatcher in terms of the new one with `pure environment`. Export both additions from
`pg-migrate-cli/src/Database/PostgreSQL/Migrate/CLI.hs`.

Change `examples/basic/app/Main.hs` to parse first. Move the existing definition and plan error
handling, then the URL lookup and environment construction, into the action passed to the
dispatcher. Retain the common rendering and exit path. Never supply a dummy plan or catch and ignore
definition failures. In `pg-migrate-cli/test/unit/Test/Handler.hs` pass an action that fails if
evaluated for file commands and count calls for a plan command. Keep tests of the original
dispatcher. In `pg-migrate-cli/test/unit/Test/Parser.hs` use the new parser for help and completion
and compare representative old and new calls with a valid fixture plan. Switch
`pg-migrate-cli/test/help-fixture/Main.hs` to the new parser and remove its plan construction.
Regenerate `pg-migrate-cli/test/golden/help/new.txt`, the expected help text compared by the test
suite. Review any other help changes individually.

Run the rebuilt example below before extending documentation. Mirror that working main function in
`docs/user/cli-integration.md` and `docs/user/quickstart.md`, including where the environment is
constructed, which commands require it and how outcomes are rendered. Correct the configuration
precedence discussion. Update `docs/user/manifest-authoring.md` with slug rules, manual override,
atomic replacement limits and the need to finish SQL and rebuild. Explain the named failure in
`docs/user/troubleshooting.md`. This milestone passes when the real rebuilt executable accepts help
and filesystem commands without credentials, rejects the unfinished plan by name and recovers after
the SQL is filled in.

### 4. Verify and publish the 1.3 release

Follow `docs/reference/release-policy.md` and reset `docs/release-checklist.md` for this candidate.
Recheck Hackage and upstream Git tags before allocating 1.3.0.0. Consumers with
`>=1.2 && <1.3`, `^>=1.2.0.0`, or exact pins such as those in `mori://shinzui/mondo`
(project-relative `cabal.project`, artifact URI pending) need a bounds update to opt in.

Set the same version in `pg-migrate/pg-migrate.cabal`, `pg-migrate-embed/pg-migrate-embed.cabal`,
`pg-migrate-cli/pg-migrate-cli.cabal`, `pg-migrate-import-codd/pg-migrate-import-codd.cabal`,
`pg-migrate-import-hasql-migration/pg-migrate-import-hasql-migration.cabal`,
`pg-migrate-test-support/pg-migrate-test-support.cabal` and
`examples/basic/pg-migrate-basic-example.cabal`. Set internal package bounds to
`>=1.3 && <1.4` and leave unrelated dependencies alone.

Date the six sibling `CHANGELOG.md` entries. Explain the old and new default names, how to request
the old basename explicitly, the new diagnostic, unchanged parser signature and opt-in parse-first
wiring. Record any impact on consumers inspecting the generic Haskell representation of errors.
Update `README.md`, `docs/reference/public-api.md`, `docs/reference/compatibility.md`,
`docs/reference/release-policy.md`, the quickstart's minimum versions and the bundle logs
`docs/user/log.md` and `docs/reference/log.md`. Keep ledger, manifest and JSON schemas at version 1.
Do not claim publication in advance.

Run the release checks below. In a disposable copy also build the original 1.2 example against the
new libraries to prove the old parser and dispatcher still compile after updating package bounds.
Record the accepted commit and tag. With operator authorization, publish the six library archives
to Hackage and the annotated tag and release notes to GitHub. Record the verified publication
endpoints.


## Concrete Steps

Start at the repository root. Use a POSIX machine with Nix and the project's GHC 9.12.4 shell. Run
the following Cabal commands inside that shell, returning to the root after each subshell. Use the
core and embed unit suites for milestone 1, the embed and CLI unit suites for milestone 2 and both
commands for milestone 3. Each selected suite should report `PASS`.

```bash
nix develop
cabal test pg-migrate:pg-migrate-unit pg-migrate-embed:pg-migrate-embed-test pg-migrate-cli:pg-migrate-cli-test
cabal test pg-migrate-embed:pg-migrate-embed-recompilation
```

To capture help, run the built fixture without Cabal's build messages. Inspect the diff and run the
CLI suite again.

```bash
cabal build exe:pg-migrate-cli-help-fixture
fixture=$(cabal list-bin exe:pg-migrate-cli-help-fixture)
"$fixture" new --help | sed 's/ *$//' > pg-migrate-cli/test/golden/help/new.txt
git diff -- pg-migrate-cli/test/golden/help
cabal test pg-migrate-cli:pg-migrate-cli-test
```

For the application check, run this Bash block at the root inside the shell. Use a fresh copy of the
edited packages, including uncommitted source changes. The first rebuild must actually embed the
comment. A test that runs only the original binary misses the failure.

```bash
(
  set -eu
  work=$(mktemp -d)
  echo "$work"
  cp -R cabal.project pg-migrate pg-migrate-* examples "$work/"
  cd "$work"
  unset DATABASE_URL
  m=examples/basic/migrations/accounts/manifest
  target=exe:pg-migrate-basic-example
  cabal build "$target"
  app=$(cabal list-bin "$target")
  "$app" new --manifest "$m" --description "Add account status"
  printf '%s\n' 0001-create-accounts.sql 0002-add-account-status.sql | cmp - "$m"
  printf '%s\n\n' '-- Add account status' | cmp - "$(dirname "$m")/0002-add-account-status.sql"
  cabal build "$target"
  app=$(cabal list-bin "$target")
  "$app" --help
  "$app" new --help
  "$app" check --manifest "$m"
  if "$app" plan >plan.log 2>&1; then exit 1; fi
  grep -F 'accounts/0002-add-account-status: InvalidSql EmptySql' plan.log
  "$app" new --manifest "$m" --description 'Add... Profile!' --json > new.json
  jq -e '.schemaVersion == 1 and .ok == true and (.data.path | endswith("0003-add-profile.sql"))' new.json
  test "$(tail -1 "$m")" = 0003-add-profile.sql
  for file in 0002-add-account-status.sql 0003-add-profile.sql; do
    printf 'SELECT 1;\n' >> "$(dirname "$m")/$file"
  done
  cabal build "$target"
  DATABASE_URL=postgresql://localhost/unused "$(cabal list-bin "$target")" list
)
```

For release preparation at the root, use Mori to check current consumers and compare the registry
responses with upstream tags. Run the remaining checks in the development shell with the
documentation tools installed. Inspect formatting changes before committing. The final command
deliberately injects a forbidden dependency and must fail specifically because the closure contains
`base`. Run it separately from the positive checks.

```bash
mori registry dependents shinzui/pg-migrate --packages
git ls-remote --tags origin
for p in pg-migrate pg-migrate-*; do
  curl -fsSL "https://hackage.haskell.org/package/$p.json"
  (cd "$p" && cabal check) || exit 1
done
nix fmt
git diff --check
just docs
mori validate
mori show --full
mori register --local
mori registry show shinzui/pg-migrate --full
cabal haddock all
cabal sdist all
just production-closure
CHECK_PRODUCTION_CLOSURE_EXTRA_FORBIDDEN=base just production-closure
```

For the compatibility build, run from the root after the version bump. This restores only the old
example in a temporary workspace and updates its three pg-migrate dependency bounds.

```bash
(
  set -eu
  old=$(mktemp -d)
  cp -R cabal.project pg-migrate pg-migrate-* "$old/"
  git archive v1.2.0.0 examples/basic | tar -x -C "$old"
  sed -i.bak -e '/pg-migrate/s/>=1.2 && <1.3/>=1.3 \&\& <1.4/g' "$old/examples/basic/pg-migrate-basic-example.cabal"
  cd "$old"
  cabal build exe:pg-migrate-basic-example
  cabal run exe:pg-migrate-basic-example -- --help
)
```

From the root outside the development shell, use Bash to run both database versions from
`.github/workflows/ci.yml`. Use a disposable checkout or worktree of the release candidate with
fresh `.dev` directories. The matrix shells initialize separate local clusters. The trap below stops
only a server started successfully by this run. The second build in each shell exercises unpacked
source distributions, the archives Cabal would publish. Adjust the version once if the candidate
changed.

```bash
for major in 17 18; do
  nix develop ".#postgresql$major" -c bash -euo pipefail <<'GATE' || exit 1
pg_ctl start -w -l "$PGLOG" -o "--unix_socket_directories=$PGHOST" -o "-c listen_addresses="
trap 'pg_ctl stop -D "$PGDATA"' EXIT
cabal update
just create-database
just acceptance
archives=$(mktemp -d)
cabal sdist all --output-directory="$archives"
cd "$archives"
for archive in *-1.3.0.0.tar.gz; do tar -xzf "$archive"; done
test "$(find . -mindepth 2 -maxdepth 2 -name '*.cabal' | wc -l)" -eq 7
printf 'packages: */*.cabal\nwith-compiler: ghc-9.12.4\ntests: True\n' > cabal.project
cabal build all
cabal test all
GATE
done
```

Expect both of these lines plus passing unpacked suites. Record the actual evidence in the release
checklist.

```text
PostgreSQL 17 acceptance: PASS (15 groups)
PostgreSQL 18 acceptance: PASS (15 groups)
```

After checking the release commit and confirming the tag is unused locally and upstream, create and
verify the annotated local tag at the accepted commit from the root. Use a signed tag if required by
the release operator. Do not move an existing tag.

```bash
git status --short
git log -1 --oneline
git tag --list v1.3.0.0
git ls-remote --tags origin refs/tags/v1.3.0.0
```

Only the log command should print anything. Confirm that it names the tested commit before running
the following commands.

```bash
git tag -a v1.3.0.0 -m 'pg-migrate 1.3.0.0' HEAD
test "$(git rev-parse 'v1.3.0.0^{commit}')" = "$(git rev-parse HEAD)"
```


## Validation and Acceptance

The first `new` command in the example must report a path ending in `0002-add-account-status.sql`.
The two byte comparisons must be silent. After recompilation, both help commands must print usage
and exit successfully. The manifest check lists checksums even though one file contains only a
comment. The failed plan command must include this text before any credential lookup.

```text
accounts/0002-add-account-status: InvalidSql EmptySql
```

The second creation must return JSON with `schemaVersion` 1, `ok` true and `data.path` ending in
`0003-add-profile.sql`. After filling in both files and rebuilding, `list` must show both new names
in order. The example uses the URL only to construct settings for this command. Verify that the
updated help fixture, parser completion, CLI exit classes, JSON tests, invalid descriptions,
explicit-name collisions and failed replacement tests still pass. Read the published-facing guides
against the tested startup order. Release acceptance requires passing checks for the selected commit
and a matching tag. Record local tagging and any authorized publication separately.


## Idempotence and Recovery

Use a new temporary directory each time. Repeating `new` intentionally consumes another number.
Inspect a failed run in the printed workspace and rerun from a fresh copy. Never edit applied
migrations or repair the database for this test. After a real authoring failure, inspect the
manifest and sibling files before retrying. Preserve any user SQL, reconcile unlisted files and
resolve cleanup errors first. A malformed or missing file can still block compilation. The promised
recovery applies to readable, listed files with unfinished SQL.

Keep existing PostgreSQL instances untouched. If startup reports an occupied directory, use a fresh
checkout for the matrix. Rebuild archives after source changes and rerun affected checks. If a tag
already exists, verify its target and reuse it only for the identical accepted commit. Otherwise
allocate a fresh compatible version and refresh its evidence. Never overwrite an existing release.


## Interfaces and Dependencies

The new public signatures in `Database.PostgreSQL.Migrate.Embed` and
`Database.PostgreSQL.Migrate.CLI` use the existing text type, parser library and application-owned
environment. The IO action delays all environment effects until a command needs them.

```haskell
withMigrationDescription :: Text -> NewMigrationOptions -> NewMigrationOptions
migrationCommandParserWithoutPlan :: Parser MigrationCommand
runMigrationCommandWith :: IO CliEnvironment -> MigrationCommand -> IO CliOutcome
```

Keep these existing uses available through the public modules, including the pattern exported with
`Database.PostgreSQL.Migrate.DefinitionError`.

```haskell
newMigrationOptions :: FilePath -> Maybe FilePath -> ByteString -> Either AuthoringError NewMigrationOptions
migrationCommandParser :: MigrationPlan -> Parser MigrationCommand
runMigrationCommand :: CliEnvironment -> MigrationCommand -> IO CliOutcome
pattern InvalidSql :: SqlError -> DefinitionError
```

Use existing dependencies only. The CLI owns description validation, comment construction and
rendering. The embedding library owns filename selection and filesystem writes. The core owns
identifier and SQL validation. No plan resolution, connection acquisition or credentials are needed
for help, completion, `check` or `new` in the updated example.
