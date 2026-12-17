# Bundle Update Log

## 2026-12-17
* **Adoption**: Adopt the `cross-repository-improvement-requests` profile (`coordination.improvementRequests`) from https://raw.githubusercontent.com/shinzui/okf-profiles/v0.23.0/package.dhall sha256:a3343fd47e2cc51907ae81ccaec2f3957e048e37545df7ecb0bcac8604d4cab0.

* **Addition**: IR-1 requests description-derived names for `new`, invalid-SQL errors that name their migration, and a CLI that parses without the application's plan, after Mondo's FRIC-7 (mori://shinzui/mondo/okf/friction-log/concepts/FRIC-7) found an unfinished migration broke even `--help`.

* **Completion**: Complete IR-1; plan 23 shipped it in pg-migrate 1.3.0.0, and Mondo confirmed every acceptance item against its migrate executable.
