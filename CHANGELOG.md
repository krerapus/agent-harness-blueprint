# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

### Added

### Changed

### Fixed

## [1.7.1] - 2026-12-21

### Highlights

- Known-projects dashboard shows the last update-check sync and yellow `UPDATE AVAILABLE` panel
- `check` forces a CLI and core pack refresh before a project is picked
- Update panel border accounts for sparkles width

### Added

- Known-projects dashboard shows the last update-check sync and yellow `UPDATE AVAILABLE` panel; `check` forces a CLI and core pack refresh

### Changed

- Known-projects dashboard puts the sync line under the CLI version and drops the repeated tagline and package version

### Fixed

- `UPDATE AVAILABLE` panel counts sparkles as 2 columns so the top border matches the box width

## [1.7.0] - 2026-12-20

### Highlights

- Custom install depths: `standards`, `harness`, and `custom` component selection
- Profile `research` with vault seed projection
- `/init-project` inventory, `install-standards`, and `blueprint dev`

### Added

- Contributor skill `update-docs-release` — after a CLI, pack, or Formula release, refresh blueprint-docs and open a pull request. A person merges.
- Offline `package_skill_names` fallback includes `init-project`
- Generic root **seed projection** (`lib/blueprint/seed.sh`): profile `seed:` / `<bp>/seed` copied with managed markers; research harness install always seeds
- Profile **`research`** in picker/resolve/switch; thin **switch cleanup** of previous managed exclusive extras
- Custom install depth: `blueprint install --depth custom --components standard,skill,workflow,memory` (additive; hard deps; state `depth` + `components`); pack metadata `install_components.yaml`
- `--depth standards|harness|custom`, `--seed` (custom+research); product doc `docs/install-depths.md`
- `blueprint install-standards` — project commands + rules only (no skills); defaults `--target` to the current working directory
- Target picker Actions: `cwd` to lock the current directory as the consumer project
- `blueprint dev` — local developer suite (`up|env|status|install|standards|sync|doctor|smoke|clean`) with isolated `.tmp-dev/` XDG sandbox

### Changed

- Interactive menu drops **7) standards** (use **install → depth Standards**); package **contrib** renumbers to **7**
- Profiles docs include `research`; switch help lists four profiles
- Graduated install-depth ideation → `docs/install-depths.md`; knowledge PROPs → assets `docs/knowledge-management.md` (ideation keeps Research System only)
- Offline `package_skill_names` fallback includes knowledge skills (`discover` / `assess` / `update` / `review` / `manage-knowledge`)
- Custom / update: `HARNESS.md` is component-filtered from pack template (`BP:IF` markers + Custom install banner); full harness depth still ships the complete body
- `.agent-blueprint.yaml` schema_version 2 records `depth` + `components` on install / install-standards
- Managed `.gitignore` now ignores `.agent-blueprint.yaml` (with `.agent-blueprint.local.yaml`)

### Fixed

- Every install syncs `HARNESS.md` to that depth/selection: full rewrite on harness; filtered on custom skill|memory; remove managed file on standards / custom rules-only
- Re-install `--depth harness` after custom (or standards) refreshes filtered `HARNESS.md` to the full body


## [1.6.0] - 2026-10-01

### Highlights

- Landing-menu update check for CLI + core packs (yellow `UPDATE AVAILABLE` panel)
- Named `--target` for workspace (`blueprint`) and package repos; clearer `install-contributor`
- Support for `/do` + `grill-me` skill names from assets core 1.5.3

### Added

- Landing menu update check: yellow `UPDATE AVAILABLE` panel when a newer CLI release and/or `core` (skills) pack is available (cached, fail-open offline)
- Grandfather `do` / `grill-me` skill names; document `/do` in slash-commands inventory
- `--target` names: `blueprint` → workspace root (three package repos); `agent-harness-blueprint` | `assets-blueprint` | `homebrew-blueprint` → one package; `install-contributor` works on either
- `scripts/render-release-notes.sh` — compact GitHub Release notes from CHANGELOG `### Highlights` (wired into CLI Release / Pre-release)

## [1.5.0] - 2026-09-29

### Highlights

- `install` now bootstraps harness + runtimes (former `init` removed)
- `blueprint auth` for one-time GitHub/GitLab + git identity
- `blueprint assets` for independently versioned packs
- `switch` profile + `product` profile (replaces `startup`)
- Pre-release → production workflow; Formula auto-bump on CLI Release

### Added

- `blueprint auth` — one-time GitHub/GitLab login (wraps `gh`/`glab`) plus `auth git` identity under `~/.config/blueprint/credentials/git`; `install` applies local `git config`; `doctor` reports auth status
- `blueprint switch <profile>` (+ TUI menu **6) switch**) to change install profile while keeping runtimes/skill-mode from state
- Contributor skill `update-changelog` (via `install-contributor`) — Keep a Changelog workflow for package repos
- Docs: `docs/profiles.md`, [docs/release-workflow.md](docs/release-workflow.md), [docs/release.md](docs/release.md), [docs/homebrew.md](docs/homebrew.md)
- Human-triggered **CLI Pre-release** then **CLI Release** (production / latest + Formula auto-merge)
- Production packaging: `scripts/package-release.sh`, `scripts/verify-release-archive.sh`, `scripts/bump-homebrew-formula.sh`, `tests/cli/package-release.sh`
- Three-repo architecture: CLI, assets (`assets-blueprint`), Homebrew tap — see `docs/architecture-split.md`
- `blueprint assets {list,install,update,doctor}` with XDG cache and sibling `assets-blueprint` discovery
- `builtin/` offline bootstrap templates; XDG config under `~/.config/blueprint/`
- Consumer state pins `assets.core` alongside CLI `version`
- `--skill-mode rebase|merge` on `install` / `sync` / `update`
- Skills: `generate-test-cases`, `update-api-docs`; skill naming standard + `doctor` name checks
- Conflict overwrite UX, `blueprint clean`, Known-projects status icons
- Package-only contributor harness (`contributor/`) and `blueprint install-contributor`
- Community health files (license, contributing, code of conduct, security, GitHub templates)
- `rm` alias for `del`

### Changed

- Merged former `init` into `install` (one-step harness + runtime bootstrap); `blueprint init` errors with a pointer to `install`
- `install-contributor` only for blueprint package checkouts; requires prior `install`
- Profile rename: `startup` → **`product`** (`startup` kept as legacy alias)
- Removed in-tree pack mirrors; packs resolve via assets checkout / cache only
- Docs SoT cleanup: merged `distribution.md` into `release.md`; `SECURITY.md` → `krerapus` + 1.5.x
- Dropped redundant `builtin/VERSION`; packaging allows `VERSION-rc.N` artifact names while `./VERSION` stays on the base semver
- `del` keeps non-blueprint runtime files; `--runtime codex` → `.agents/`; `--runtime all` includes Codex
- `generate-test-cases` writes under `.testiny/`; Testiny header uses `Section`
- Releases are `workflow_dispatch` only; CLI Release auto-merges Homebrew Formula when `bump_formula=true`

## [1.2.0] - 2026-08-03

### Added

- `blueprint` CLI with interactive menu and commands: `init`, `install`, `update`, `sync`, `del`, `doctor`
- Blueprint profiles: `default`, `engineering`, `startup`
- Optional GitLab overlay (`--overlay gitlab`)
- Multi-runtime projection (`--runtime cursor|claude|all`)
- Managed consumer contract via `HARNESS.md` and harness reference injection into `AGENTS.md` / `agents.md`
- Memory skeletons and preserve-local sync behavior
- Remote `source` URL cache under `$XDG_CACHE_HOME/blueprint/repos/`
- Package docs under `docs/` and example consumer under `examples/consumer/`
- CLI smoke and harness ownership tests under `tests/cli/`

### Changed

- Harness skills, workflow, and TUI refinements for install/sync flows

[Unreleased]: https://github.com/krerapus/agent-harness-blueprint/compare/v1.7.1...HEAD
[1.7.1]: https://github.com/krerapus/agent-harness-blueprint/releases/tag/v1.7.1
[1.7.0]: https://github.com/krerapus/agent-harness-blueprint/releases/tag/v1.7.0
[1.6.0]: https://github.com/krerapus/agent-harness-blueprint/releases/tag/v1.6.0
[1.5.0]: https://github.com/krerapus/agent-harness-blueprint/releases/tag/v1.5.0
[1.2.0]: https://github.com/krerapus/agent-harness-blueprint/releases/tag/v1.2.0
