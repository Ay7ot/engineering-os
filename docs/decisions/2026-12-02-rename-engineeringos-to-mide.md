# Rename EngineeringOS to Mide

Date: 2026-12-02
Status: accepted, operator-approved 2026-12-02

## Context

`EngineeringOS` described the category, not the capability. It promised an
operating system, which the engine is not: it is a workflow and memory layer that
sits under an editor. The name also competed with every other English
"engineering" brand, and the CLI (`eng`) was disconnected from the product.

Mide is the short form of the operator's Yoruba name, and the name means "my joy
has arrived." That is the promise of the system: the agent arrives with the
project's context, decisions, state and standards instead of starting from zero.
It is short, personal, and a clean CLI (`mide`).

## Decision

Rename the engine and its installed surfaces to Mide:

| Surface | New name |
|---|---|
| Brand | Mide |
| CLI | `mide` |
| Engine directory | `~/Mide` |
| Runtime directory | `~/.mide` |
| Environment | `MIDE_HOME`, `MIDE_DATA` |
| MCP server | `mide-memory` |
| Claude output style | `Mide Lead` |
| Engine repo | `Ay7ot/mide-engine` |
| Data repo | `Ay7ot/mide-data` |
| Data project key | `mide` |

The rename is one cutover with compatibility for one release: the `eng` shim,
the `~/EngineeringOS` symlink, the `ENGINEERING_OS_*` env fallbacks, the legacy
MCP key, the legacy manifest, the legacy Claude block, and the legacy output
style are all migrated or preserved. Historical records keep the old name by
design; a naming-history note explains it.

## Alternatives

- **Keep EngineeringOS.** Rejected: it is a category label, it overpromises an
  operating system, and it is not personal.
- **Keel, Gantry, Praxis, Steward.** Rejected: each competes in a crowded English
  metaphor space, and each has an existing dev-tool collision.
- **Ona (path, craft), Ile (home), Ise (work).** Meaningful Yoruba alternatives,
  but the operator's own short name is stronger, shorter, and already the name
  the operator uses.
- **Mide.** Chosen.

## Consequences

- About 200 files mention the old name. Most are historical. The current source,
  docs, tests and editors are updated; historical ADRs, research, state logs and
  the frozen OpenCode fixture are not.
- The live surfaces are the editor configs, two LaunchAgents, the runtime
  scripts, the data repo, the droplet and both GitHub repos. They are migrated
  with backups, compatibility links and a rollback path. The runtime directory,
  LaunchAgents, data project key, droplet and GitHub renames are out-of-repo
  cutover surfaces; they are tracked in the rename work order, not this engine
  pull request.
- `mide.com` belongs to Midé Technology, an engineering R&D firm. The public repo
  uses `mide-engine` to disambiguate, and the project does not depend on the
  domain. npm has no `mide` package; PyPI has an unrelated `mide` package.
- The old name remains in historical records and compatibility shims for one
  release, then the shims are removed.

## Migration

1. Engine source, adapters, MCP server, docs and tests, including the legacy
   manifest/block/style/MCP migrations.
2. Local editor installs and the `~/Mide` path move, with the old path kept as a
   symlink.
3. GitHub repo renames, the data project key and DB migration, and the droplet
   path move.
4. Remove the compatibility shims after one release.

Verification: the full test suite, `mide health`, a second `mide sync` that
changes nothing, an MCP round-trip, a config audit for old paths, GitHub CI and
the ruleset, and the mandatory reviewer and security verdicts for the exact head
SHA. Rollback: restore the config and data backups, move the directory back, and
reload the old LaunchAgents.
