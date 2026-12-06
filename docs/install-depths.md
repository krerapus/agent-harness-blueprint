# Install depths

User picks **depth** × **profile** × **runtime** (+ optional **overlay** / **seed**). Depth controls *how much*; profile controls *which extras*; runtime controls *where*.

```text
DEPTH  ×  PROFILE  ×  RUNTIME  [× OVERLAY] [× SEED]
  │         │           │            │          │
  │         │           │            │          └─ research vault seed (when profile=research)
  │         │           │            └─ forge extras (e.g. gitlab) — optional
  │         │           └─ cursor | claude | codex | all
  │         └─ default | engineering | product | research
  └─ standards | harness | custom
```

Machine prerequisites: Blueprint CLI + `blueprint assets install core` (Layer 0). This doc covers **consumer project** projection depths.

## Depths

| Depth | Command | User gets |
|---|---|---|
| **Standards** | `install-standards` or `install --depth standards` | Commands + rules only |
| **Harness** | `install` (default) | Full: `HARNESS.md` + agent reference, memory if absent, commands, rules, skills, templates; research seed when profile=`research` (when packaged) |
| **Custom** | `install --depth custom --components …` | Additive subset of components; deps resolved with confirm |

State: `.agent-blueprint.yaml` records `depth` and `components` (schema_version 2).

## Custom components

| Component | Installs |
|---|---|
| `standard` | Rules only |
| `skill` | Skills (honors profile includes) |
| `workflow` | Commands (+ overlay commands if gitlab) |
| `memory` | Root memory templates if absent + profile templates |

- Hard deps: `skill` → `standard`, `workflow` → `standard` (auto-added).
- Soft deps: warn + optional confirm (e.g. skill without memory).
- Re-run **adds** components only — does not uninstall.
- Interactive picks: `1` rules, `2` skills, `3` commands, `4` memory.

### Custom `HARNESS.md`

- **Every install syncs `HARNESS.md` to that install** (not left stale from a prior depth).
- Written when this install selects `skill` and/or `memory` — body is **component-filtered** from the pack template (`BP:IF` stripped; Custom install banner). Filter follows **this run’s** `--components` (after hard deps), not the additive file inventory.
- `standard` and/or `workflow` only → **removes** managed `HARNESS.md` (same as standards depth).
- Full harness depth → always rewrites the complete unfiltered body.
- `update` refreshes from current state depth/components.

## Profiles

| Profile | Extra vs default |
|---|---|
| `default` | Core harness set |
| `engineering` | Commit/review depth; optional gitlab overlay |
| `product` | PRD/ADR (and related) templates |
| `research` | Vault seed projected to `TARGET_DIR` (skills deferred to M1) |

### Depth × research seed

| Depth | Seed |
|---|---|
| Harness + research | Seed always (`project_blueprint_seed`) |
| Standards + research | No skills, no seed |
| Custom + research | Seed only with `--seed` / checkbox |

`install-standards research` is allowed (standards depth + research profile name).

## Runtimes

`cursor` → `.cursor/` · `claude` → `.claude/` · `codex` → `.agents/` · `all`

## Profile switch cleanup

`switch` removes the previous profile’s **Blueprint-managed exclusive extras** only (e.g. product `prd.md`, GitLab overlay commands) — never user custom files, and never research vault seed content. Separate from Custom additive installs.

## Examples

```bash
# Full harness
blueprint install default --runtime cursor --target /path/to/repo

# Standards only (cwd default target)
blueprint install-standards default --runtime cursor

# Custom: rules + skills (standard auto-added)
blueprint install default --depth custom --components skill --runtime cursor --target /path/to/repo

# Later: add memory (additive)
blueprint install default --depth custom --components memory --runtime cursor --target /path/to/repo

# Research vault (harness + seed)
blueprint install research --runtime cursor --target /path/to/vault
```

See also: [setup.md](setup.md) · [profiles.md](profiles.md) · pack metadata `install_components.yaml` · Research System ideation under [ideation/](ideation/).
