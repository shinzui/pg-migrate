# ADR-1. Defer migration CLI environment construction

Accepted on 2026-12-17.

An executable embeds the manifest and exact SQL bytes at compile time. Runtime component
construction validates SQL and can fail while an author is drafting a migration. Help,
completion, manifest checks, and new migration creation can work with readable,
manifest-listed files even when a plan cannot be constructed.

Parse with `migrationCommandParserWithoutPlan` before evaluating the application's
plan or database configuration. Pass an application-owned environment action into
`runMigrationCommandWith`. The dispatcher invokes it once for a plan-dependent command
and skips it for `check` and `new`. The action handles definition and plan failures
before reading connection configuration. This keeps startup policy and rendering in
the application while the library owns which commands require the environment.

The embed library owns filename inference and safe file creation. It accepts an
optional naming description independently of initial SQL bytes. The CLI validates
the description and supplies both the hint and the original comment bytes.
