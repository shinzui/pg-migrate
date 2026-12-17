---
type: Guide
title: CLI integration
description: Mount the reusable pg-migrate-cli commands in a service executable and integrate them with application configuration.
docId: DOC-2
tags: [cli, optparse-applicative, commands, configuration]
generated:
  by: human:nadeem
  at: 2026-07-13T20:33:37Z
---

# CLI integration

`pg-migrate-cli` is a reusable library, not a standalone executable. The application
supplies the exact embedded plan and owns configuration precedence, credentials, streams,
logging, and the final process exit code. The library supplies parsers, command dispatch,
structured outcomes, and text or JSON rendering.

This boundary prevents an executable installed independently of the service from
discovering a different migration plan at runtime.

## Mount the command parser

With `pg-migrate-cli` 1.2.1.0 or later, parse the command before constructing the plan.

```haskell
import Database.PostgreSQL.Migrate.CLI
import Options.Applicative

parseMigrationCommand :: IO MigrationCommand
parseMigrationCommand =
  execParser
    ( info
        (migrationCommandParserWithoutPlan <**> helper)
        (fullDesc <> progDesc "Manage the service migration plan")
    )
```

You may use this parser as the whole administrative executable, as the
[`examples/basic`](../../examples/basic/app/Main.hs) application does, or nest it under a
service-owned subcommand.

Help and shell completion finish during parsing. Existing applications can still call
`migrationCommandParser plan` with their current signature.

## Supply the default connection

Build the environment in an action that validates the plan before reading configuration.
This example uses an `applicationPlan` defined as in the [quickstart](quickstart.md).

```haskell
import Data.Text qualified as Text
import Database.PostgreSQL.Migrate
import Database.PostgreSQL.Migrate.CLI
import Hasql.Connection.Settings qualified as Settings
import Migrations (applicationPlan)
import System.Environment (lookupEnv)

buildEnvironment :: IO CliEnvironment
buildEnvironment = do
  plan <-
    case applicationPlan of
      Left definitionError -> fail (show definitionError)
      Right (Left planError) -> fail (show planError)
      Right (Right validPlan) -> pure validPlan
  databaseUrl <- lookupEnv "DATABASE_URL" >>= maybe (fail "DATABASE_URL is required") pure
  pure (cliEnvironment (Settings.connectionString (Text.pack databaseUrl)) plan defaultRunOptions)
```

If the application already owns a connection-acquisition bracket, adapt it once and keep
the dedicated-connection guarantee:

```haskell
let provider = connectionProvider applicationConnectionBracket
    environment =
      cliEnvironmentWithConnectionProvider
        provider
        plan
        defaultRunOptions
```

Every database operation needs one dedicated connection for its entire session lock,
execution, and cleanup. Do not implement a provider by checking a connection out of a pool
for each individual statement.

Database-backed commands use `--database-url URL` when provided and fall back to the
`CliEnvironment` connection otherwise. The application still decides how to construct
that environment. The example requires `DATABASE_URL` when building it, even when a
command supplies an override.

## Configure runner defaults

Build options from `defaultRunOptions` with functional modifiers:

```haskell
import Database.PostgreSQL.Migrate

let runOptions =
      withEventHandler emitMigrationEvent
        $ withStatementTimeout (Just 120)
        $ withLockWait (WaitFor 30)
        $ defaultRunOptions
```

Durations are `NominalDiffTime` values in seconds in the Haskell API.
`withStatementTimeout (Just duration)` requires a strictly positive duration; zero and
negative values fail with `InvalidStatementTimeout` before a connection is acquired. Use
`Nothing` when no temporary statement-timeout override is wanted.

On `up` and `repair`, an absent execution flag preserves the corresponding application
setting. The command-line `--no-wait`, `--lock-timeout MILLISECONDS`, and `--wait` flags
explicitly replace the lock policy for that command. `--statement-timeout MILLISECONDS`
sets a temporary timeout, while `--no-statement-timeout` explicitly disables it. The three
lock flags are mutually exclusive, as are the two statement-timeout flags.

The conservative defaults use the `pgmigrate` ledger schema, the project lock key,
indefinite lock waiting, no statement timeout, rejection of unknown stored migrations,
and no event callback. Read the [locking and timeout guide](../operations/locking-and-timeouts.md)
before choosing production limits.

`withUnknownMigrationsPolicy` configures how execution, repair, and history import treat
unknown stored rows. `migrationStatus` also honors that policy, while
`verifyMigrationPlan` remains unconditionally strict. Keep the default
`RejectUnknownMigrations` unless applications intentionally share one ledger; selecting
`AllowUnknownMigrations` does not relax validation of migrations owned by the active plan.

Use `withEventHandler` for application logging or telemetry. Events describe defined
lifecycle and durable boundaries; they do not change commit, rollback, or retry behavior.
If an event callback throws, the command returns a structured error and preserves an
underlying migration error when one already exists.

## Dispatch and render

Pass the environment action to the dispatcher.

```haskell
parsedCommand <- parseMigrationCommand
outcome <- runMigrationCommandWith buildEnvironment parsedCommand
```

`check` and `new` skip the environment action and use only the requested files. All
other commands run it once. `plan` and `list` need the plan and never open a database
connection. Applications that already have an environment can still use
`runMigrationCommand environment parsedCommand`.

Choose the renderer from the parsed command's `OutputOptions`.

```haskell
case commandOutputFormat parsedCommand of
  TextOutput -> Text.IO.putStrLn (renderMigrationCommandText outcome)
  JsonOutput ->
    LazyByteString.putStrLn
      (Aeson.encode (renderMigrationCommandJson outcome))
```

Text output is for operators and may improve between compatible package versions. JSON is
the stable automation boundary: `--json` emits schema version 1 with stable command,
success, data, and error structure. See the [JSON v1 reference](../reference/json-v1.md).
Do not parse rendered text or `Show` output in automation.

The application also chooses how the result maps to process exit:

```haskell
exitCode :: ExitClass -> System.Exit.ExitCode
exitCode exit =
  case exit of
    ExitSucceeded -> System.Exit.ExitSuccess
    ExitVerificationFailed -> System.Exit.ExitFailure 2
    ExitUsageFailed -> System.Exit.ExitFailure 64
    ExitExecutionFailed -> System.Exit.ExitFailure 1
```

The four classes distinguish success, a valid strict verification report containing
issues, invalid command inputs or authoring state, and runtime execution failure. Keep the
mapping stable within the application if deployment automation relies on it.

## Command guide

| Command | Database | Purpose |
| --- | --- | --- |
| `plan` | no | show component order and dependencies |
| `list` | no | list declared migration metadata and checksums |
| `check --manifest PATH` | no | validate manifest syntax, file membership, and checksums |
| `status` | yes | summarize applied, pending, unknown, and inconsistent ledger state |
| `verify` | yes | strictly compare the complete declared plan with the ledger |
| `up` | yes | apply the complete validated pending plan |
| `repair COMPONENT/MIGRATION` | yes | perform one confirmed repair after operator inspection |
| `new` | no | create one SQL file and append it to a manifest |

All commands support `--json`. `plan`, `list`, `status`, and `verify` accept
`--component COMPONENT` and `--migration MIGRATION` display filters. These filters never
change validation or execution. A filter that names no migration in the application's plan
is a usage error rather than an empty successful result. Filtered status and verification
payloads include only issues for the selected migrations, but the exit class is still
computed from the complete report so a filtered view cannot conceal a failure. In
particular, `up` has no component, count, or target option: it always advances the complete
plan.

### Inspect before execution

A typical review sequence for a new artifact is:

```console
my-service-migrate plan
my-service-migrate list
my-service-migrate status --database-url "$DATABASE_URL"
my-service-migrate verify --database-url "$DATABASE_URL"
```

Strict `verify` reports pending migrations as issues, so a new artifact normally returns
`ExitVerificationFailed` with the expected pending suffix before deployment. Any checksum,
position, kind, mode, gap, unknown row, `Running`, or `Failed` issue needs explanation
before `up`.

### Apply the plan

```console
my-service-migrate up \
  --database-url "$DATABASE_URL" \
  --lock-timeout 30000 \
  --statement-timeout 120000 \
  --json
```

Timeout values are positive integer milliseconds. Use `--wait` to override an
application-configured finite or no-wait policy with indefinite waiting. Use
`--no-statement-timeout` to override an application-configured timeout. Choose values from
the service's operational requirements; a timeout does not make nontransactional SQL
atomic.

### Repair only after inspection

Repair targets exactly one nontransactional migration and requires an audit reason,
explicit operation, and confirmation:

```console
my-service-migrate repair accounts/0003-build-index \
  --mark-applied \
  --reason "index exists and matches reviewed definition" \
  --confirm
```

or:

```console
my-service-migrate repair accounts/0003-build-index \
  --retry \
  --reason "partial index was removed after inspection" \
  --confirm
```

Do not infer the operation from the ledger status alone. Follow the
[nontransactional repair runbook](../operations/nontransactional-repair.md) and retain the
command outcome with deployment records.

### Create a migration

```console
my-service-migrate new \
  --manifest migrations/accounts/manifest \
  --description "Add account preferences"
```

`new` derives the filename suffix from a single-line description. Use `--name` to
choose a basename explicitly. Fill in the generated SQL, run `check`, and rebuild the
application before running commands that need a plan. See
[manifest authoring](manifest-authoring.md#create-the-next-migration).

## Integrate with application configuration safely

Parse first, then resolve service configuration and secrets inside the environment action.
Use the application's normal configuration precedence to choose the default connection.
The database handlers prefer an explicit `--database-url` over that default. Render the
structured outcome once and record the target environment without logging full connection
strings.

For production, run the command from an explicit deployment job using the same reviewed
artifact as the service. Continue with the [deployment runbook](../operations/deployment.md).
