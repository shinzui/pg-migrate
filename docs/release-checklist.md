# 1.2.1.0 release checklist

The six packages share a compatible 1.2-series version. The CLI infers descriptive
filenames, applications can defer CLI environment construction, and embedded SQL
validation identifies the failing migration.

- [x] Hackage and upstream tags agree on 1.2.0.0 as the previous release. The new package
      bounds retain the 1.2 series. Cabal rejects 1.2.0.0 for the CLI's embed dependency,
      the example's CLI dependency, and the embed diagnostic test's core dependency.
- [x] All six changelogs record 1.2.1.0. Ledger, manifest, and JSON contracts use version 1.
- [x] The original 1.2.0.0 example builds against the new libraries and accepts `--help`.
- [x] The updated example rebuilds with unfinished SQL. Help, `check`, and `new` work
      without credentials, `plan` names the failing migration, and `list` recovers after
      SQL is added and embedded.
- [x] `nix fmt` and `git diff --check` pass. `cabal check` reports no issues in the six
      packages or example. All seven public facades have 100% Haddock coverage and
      `cabal sdist all` produces seven archives including the example.
- [x] The user and reference bundles pass strict OKF validation. Local Mori registration
      resolves all six packages and eight docs.
- [x] The production dependency closure passes. The injected case reports
      `core/embed/cli production closure unexpectedly contains base`.
- [x] PostgreSQL 17 and 18 each reported `acceptance: PASS (15 groups)`. All seven
      unpacked archives built from a separate Cabal project and all suites passed
      against both PostgreSQL versions.
- [x] The annotated local tag `v1.2.1.0` resolves to accepted release commit
      `954ddb6898646ae275bcd98845362028895614b6`.

Hackage uploads and GitHub publication require an explicit operator action after the
local gates.
