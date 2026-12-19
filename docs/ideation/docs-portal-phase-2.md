# Docs portal — Phase 2 (parked)

| Field | Value |
|---|---|
| ID | REQ-blueprint-docs-phase-2 |
| Status | Parked. The confirmed path is contributor skill `update-docs-release`. Version switcher and unattended sync stay here |
| Owner | `blueprint-docs` |
| Phase 1 | `feature/docs-portal` `3e76660` — VitePress site, not merged, Pages not deployed |
| Related | [blueprint-docs releases page](https://github.com/krerapus/blueprint-docs/blob/feature/docs-portal/docs/releases/index.md) |

## Why this is parked

Phase 2 was left out of the portal until one pinned set of versions exists. Re-read on 2026-12-15, the files still disagree:

| Source | Version | What it is |
|---|---|---|
| `agent-harness-blueprint/VERSION` | 1.7.0 | CLI semver in the local checkout |
| `assets-blueprint/catalog.yaml` pack `core` | 1.5.7 | Catalog declaration. `cli_compat: >=1.4.0 <2.0.0` includes 1.7.0 on paper only |
| `homebrew-blueprint/Formula/blueprint.rb` | 1.5.0 | Formula. URLs point at CLI GitHub Release `v1.5.0` |

These numbers were not installed together and were not taken from the GitHub Releases API. A sync job or a version switcher would publish that mix as a release.

## Open this again only when

1. A CLI GitHub Release, the Homebrew Formula that points at that release, and the core pack are the same pin.
2. The docs site is live from `blueprint-docs` `master` (Pages source: GitHub Actions, base `/blueprint-docs/`).
3. This note has been rewritten against those pins. Do not implement from this file as it stands.

## What Phase 2 was meant to cover

Held in Phase 1. Names only. The behavior gets redesigned at reopen:

- Automated sync from the CLI, assets, and Homebrew docs into the portal
- Aggregation of GitHub Releases and changelogs
- A version switcher and versioned routes such as `/v1/`

## Keep from Phase 1

- Conceptual pages stay in `blueprint-docs`. Commands, packs, and the Formula stay in their repos.
- Copied facts cite the upstream file and the pin. Do not invent commands or compatibility.
- Mermaid stays a diagram-page import. The Pages artifact stays `.vitepress/dist`.
- Release notes stay in the three product repos until the pin above exists.
