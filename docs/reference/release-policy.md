---
type: Reference
title: Release policy
description: PVP versioning policy for the pg-migrate packages and independent versioning of each public contract.
docId: DOC-7
tags: [release, pvp, versioning, compatibility]
generated:
  by: human:nadeem
  at: 2026-07-13T20:57:39Z
---

# Release policy

The six packages use coherent PVP-style versions. An `A.B` series bounds internal public
dependencies to `>= A.B && < A.(B+1)`. Within that range, use the first version that
provides each required API. For example, 1.2.1.0 raises the CLI's embed minimum to
`>= 1.2.1.0 && < 1.3` for `withMigrationDescription`. Public
Haskell API, ledger schema, manifest format, JSON schema, and import mapping/evidence
semantics are independent compatibility surfaces.

- Patch: fixes that preserve every public contract.
- Minor: backward-compatible API additions, new tested PostgreSQL major, or advance notice
  of a future compatibility removal. Authoring defaults may evolve when callers can
  explicitly request the earlier behavior, as with `new --name` in 1.2.1.0.
- Major: breaking public API or semantic changes, including a new major version of a
  dependency whose types appear in a package's public API.

Ledger, manifest, and JSON version numbers change only when their own contract changes; a
package major does not automatically increment all three. Every release updates package
changelogs, compatibility, acceptance evidence, Haddocks, source distributions, and the
release checklist. Publish/upload is an explicit operator action after these local gates.
