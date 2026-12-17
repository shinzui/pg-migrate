# 1.3.0.0 release checklist

The six packages move to the 1.3 series because the public SQL error representation
changes. The CLI infers descriptive filenames, applications can defer CLI environment
construction, and embedded SQL validation identifies the failing migration.

- [x] Hackage and upstream tags agree on 1.2.0.0 as the previous release.
- [x] The seven Cabal packages, including the example, use 1.3.0.0 and internal
      bounds `>= 1.3 && < 1.4`. All six changelogs record 1.3.0.0. Ledger, manifest,
      and JSON contracts use version 1.
- [x] The original example source builds against 1.3.0.0 after updating its bounds.
- [x] The updated example verifies help, manifest checking, authoring, and recovery
      from unfinished embedded SQL.
- [x] Formatting, package checks, Haddocks, source distributions, strict OKF validation,
      and local Mori registration pass.
- [x] The production dependency closure check passes and rejects the injected `base` case.
- [x] PostgreSQL 17 and 18 each passed all 15 acceptance groups and all unpacked
      archive suites. The seven tested archives match the release archives byte for byte.
- [x] The annotated tag `v1.3.0.0` points to accepted commit
      `bf470665555a1360ca222b016dfe502ea1bdf969`.
- [x] Hackage published all six packages. Each downloaded archive matches the tested
      archive byte for byte. The [GitHub release](https://github.com/shinzui/pg-migrate/releases/tag/v1.3.0.0)
      is published with the annotated tag and upgrade notes.

The superseded 1.2.1.0 candidate remains an unpublished local tag.
