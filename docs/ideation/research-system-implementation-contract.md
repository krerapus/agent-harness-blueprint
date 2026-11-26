# Implementation Contract — Research System

| Field | Value |
|---|---|
| ID | REQ-research-system-2026-11-09 |
| Status | Draft (ideation) |
| PRD | [research-system-prd.md](./research-system-prd.md) |
| Profile name | `research` |
| Consumer target | `TARGET_DIR` = Obsidian vault **or** empty folder |

## 1. Intent

Specify how to implement the Research System as an **application** delivered by Blueprint profile **`research`**, without conflating Research System milestones with Blueprint core product work.

## 2. Repository / directory ownership

| Concern | Location | Owner |
|---|---|---|
| This PRD + contract + future ideation | `agent-harness-blueprint/docs/ideation/` | Blueprint docs (process SoT) |
| Profile `research` declaration | `assets-blueprint/packs/core/blueprints/research/` | Pack (distribution) |
| Research vault seed (dirs, `_config`, templates, vault `AGENTS.md`) | Pack path under profile or `packs/core/templates/research-vault/` (choose one layout in M1; prefer colocated under `blueprints/research/seed/`) | Research System content, packaged for install |
| Research System skills (`SKILL.md` trees) | Pack: projected to `<runtime>/skills/` on install **and/or** mirrored under vault `skills/` per seed policy | Research System |
| Generic CLI projection enhancements | `agent-harness-blueprint/lib/blueprint/` | Blueprint |
| Installed live vault | `TARGET_DIR` | Research System (SoT after install) |
| Generic harness skills (`task-execution`, `do`, …) | Existing `packs/core/harness/` | Blueprint |

**Rule:** Research-domain prompts, schemas, and workflows must not be added to `default` / `engineering` / `product`. They ship only via profile `research` seed + skills.

## 3. Delivery model (confirmed)

```text
blueprint install research --runtime <cursor|claude|codex|all> --target TARGET_DIR
blueprint switch research --target TARGET_DIR
```

On install/switch to `research`, Blueprint projects:

1. Normal harness baselines as defined by profile `extends: default` (commands/rules/memory/HARNESS as today).
2. **Research Vault Infrastructure** seed into `TARGET_DIR` (tree in §5).
3. **Research System skills** into runtime skill dirs (and vault `skills/` copies if seed includes them for Obsidian-side discoverability).

`install-standards research` is **allowed**: commands + rules only — **no** research skills and **no** vault seed.

On profile **switch**, remove prior profile’s Blueprint-managed extras only; never delete user custom runtime files. See [../install-depths.md](../install-depths.md).

Blueprint is the **install/sync tool**. Runtime agents execute Research System skills against the vault SoT.

## 4. Reusable Blueprint capabilities (inspect before building)

| Capability | Reuse as |
|---|---|
| `blueprint install` / `switch` / `sync` / `doctor` / `del` | Delivery & refresh |
| Profile `extends` + `includes` | Compose `research` on `default` |
| Runtime skill/command/rule projection | Research skills into `.cursor` / `.claude` / `.agents` |
| Memory files + `task-execution` | Orchestrator planning / telemetry in vault or project root |
| `/do`, `grill-me`, Decision Engine | Optional entry for vague research outcomes |
| `research-topic` | Complementary light cited research into a **code** repo — not a substitute for this vault system |
| Quality gates / safety-rules | Publish/destructive boundaries |
| Conflict siblings / managed markers | Safe overwrite policy on sync |

## 5. Capability gaps (explicit)

| Gap | Generic or app? | Proposed resolution | Owner |
|---|---|---|---|
| Projecting non-runtime **root seed trees** (vault dirs) into `TARGET_DIR` | **Generic** | Blueprint enhancement: profile may declare `seed:` / `root_templates:` copied with managed markers + conflict policy | Blueprint (separate ideation if large) |
| Research-domain skills & vault schemas | App | Ship only in `research` profile seed | Research System |
| Background multi-agent on all runtimes | Generic + app | Adapter contract + sequential fallback in Research System; enhance Blueprint only if reusable | Split in M4 |
| HTML visualize / revisit / depth scoring | App | Research System skills + `_config` | Research System |

**Do not** reimplement install/sync/orchestration inside the Research System if Blueprint already provides them.

## 6. Target directory structure (Research Vault)

Created/updated under `TARGET_DIR` (paths relative to target):

```text
AGENTS.md                          # Research System agent entry (app-owned; respect harness-ownership if HARNESS present)

_config/
  RESEARCH_RULES.md
  KNOWLEDGE_SCHEMA.md
  QUALITY_RULES.md
  WRITING_GUIDELINES.md
  WORKFLOW.md
  APPROVAL_POLICY.md
  ADAPTIVE_DEPTH.md
  OUTPUT_CONTRACTS.md
  agents/                          # role contracts (orchestrator, researcher, …)

raw/
  _inbox/ articles/ papers/ github/ videos/ books/ ideas/ questions/

sources/
  articles/ papers/ github/ videos/ books/ other/

research/
  active/ completed/

knowledge/
  concepts/ entities/ topics/ synthesis/

indexes/
  HOME.md RAW_INBOX.md RESEARCH_INDEX.md KNOWLEDGE_MAP.md READING_QUEUE.md

logs/
  CHANGELOG.md RESEARCH_LOG.md

templates/
  raw.md source.md research_brief.md research_plan.md research_task.md
  evidence.md quick_read.md research_report.md concept.md review.md

skills/                            # optional vault-local mirrors; runtime copies are authoritative for agents
  research-orchestrator/
  research-planning/
  research-depth-assessment/
  source-triage/
  source-investigation/
  evidence-verification/
  research-analysis/
  knowledge-synthesis/
  knowledge-writing/
  html-visualize/
  knowledge-publishing/
  knowledge-revisit/
  knowledge-maintenance/
  vault-audit/
```

Plus Blueprint-managed runtime trees as today (`.cursor` / `.claude` / `.agents`, `HARNESS.md`, memory skeletons if absent).

### Raw vs sources

- `raw/` — unprocessed capture; never silently discarded.  
- `sources/` — approved, indexed, stable Source IDs.  
- Promotion requires **human approval** (Review zone).

### Active research workspace

```text
research/active/<research-id>/
  BRIEF.md PLAN.md TASKS.md
  findings/ evidence/ reviews/ drafts/
```

### Completed research

```text
research/completed/<research-id>/
  REPORT.md QUICK_READ.md SOURCES.md OPEN_QUESTIONS.md
  learning/   # optional index.html + assets
```

## 7. Component responsibilities

| Component | Responsibility |
|---|---|
| Profile `research` | Declares extends/includes/seed; no research logic in other profiles |
| Vault `_config/*` | Actionable policies (not empty stubs) |
| `_config/agents/*` | Role I/O contracts |
| Skills | Executable procedures (`SKILL.md` complete — no placeholders) |
| Orchestrator skill | Lifecycle, delegation, depth, publish gates |
| Librarian / vault-audit | Indexes, duplicates, integrity |
| html-visualize | Educational HTML designer (vanilla, offline) |
| knowledge-revisit | Short revisit sessions |
| Blueprint CLI | Install/switch/sync/conflict/doctor only |

## 8. Agent I/O contracts (minimum)

Every delegated task writes to a **dedicated path** (no shared overwrite):

| Field | Required |
|---|---|
| `task_id` | Stable ID |
| `research_id` | Parent workspace |
| `role` | Logical role name |
| `inputs` | Paths + question |
| `outputs` | Declared file paths |
| `status` | pending \| running \| done \| failed |
| `claims` | list with evidence refs + confidence |
| `limitations` | explicit |
| `errors` | on failure |

Claim classes: **verified fact** | **interpretation** | **hypothesis** | **unverified**. Contradictions must not be silently resolved.

Orchestrator validates outputs against `OUTPUT_CONTRACTS.md` before accepting tasks.

## 9. Skill specifications (M1 bar)

Each skill directory must contain a complete `SKILL.md` with: name, description (triggers), when to use / not, inputs, outputs, steps, failure handling, approval zone, and links to `_config` policies.

Naming: prefer action-object form aligned with [skill-naming](https://github.com/krerapus/assets-blueprint/blob/master/docs/standards/skill-naming.md); grandfather only if pack policy requires. Profile-local research skills may use the `research-*` / `knowledge-*` / `html-visualize` / `vault-audit` names listed in §6 as the application vocabulary (document any naming exceptions in M1).

## 10. Workflow states & transitions

Documented in `_config/WORKFLOW.md`. States match PRD lifecycle. Persist at least:

- Per-research: status in `TASKS.md` + optional `STATE.md`
- Global: `logs/RESEARCH_LOG.md`, indexes

Transitions require completion criteria; failures → retry policy or escalate to human (Publish/Review zones).

## 11. Runtime adapter interface

```text
invoke(role, task) -> { status, outputs[], error? }
capabilities() -> { subagents: bool, tools: [...], background: bool }
```

- If `subagents` false → sequential fallback.  
- No hardcoded vendor model IDs in research skills.  
- Implement adapters only for Blueprint-supported runtimes (M4).

## 12. File approval & permissions

| Zone | Agent may | Requires human |
|---|---|---|
| Auto | active research dirs, drafts, temp learning | — |
| Review | propose raw→sources, knowledge edits | approve before apply |
| Publish | propose publish/index updates | explicit approve; then auto index/log |

Filesystem permissions ≠ workflow policy; both documented in `APPROVAL_POLICY.md`. Preserve originals; idempotent creates where practical.

## 13. Error handling & recovery

- Stable Research / Source / Task IDs  
- Retries with Orchestrator ownership  
- Interrupted tasks recoverable from Markdown state  
- Parallel agents: dedicated output paths only  
- Conflict detection on sync (Blueprint conflict siblings for managed files)

## 14. Quality gates

| Gate | Checks |
|---|---|
| Evidence | Claims classified; citations present; contradictions flagged |
| Writing | Quick Read length/structure; Report completeness |
| HTML | Offline standalone; nav; no new unsupported claims |
| Publish | Human approval recorded; indexes updated |
| Vault audit | Links, duplicates, freshness warnings |

## 15. Test strategy

Manual/automated validation scenarios (from PRD brief):

1. Capture URL → `raw/`  
2. Triage + promote with approval  
3. Quick research  
4. Standard multi-agent research  
5. Depth escalation  
6. Duplicate knowledge detection  
7. Unsupported claim caught by skeptic  
8. Contradictory evidence handling  
9. Quick Read generation  
10. Standalone HTML + interaction check  
11. Publish after approval  
12. Revisit session  
13. Recover interrupted task  
14. Second supported runtime path  
15. No unauthorized overwrite of canonical knowledge  

M1 focuses on structure/config/skill completeness + capture/triage doc-tests; M2–M4 expand scenario coverage.

## 16. Implementation milestones

### M1 — Foundation (Research System + possible Blueprint seed projection)

**Scope:** Vault tree, root `AGENTS.md`, all `_config` files, agent role contracts, templates, workflow/state defs, approval policy, output contracts, complete `SKILL.md` for every listed skill (procedural content sufficient to run roles; deep behavior refined in M2–M3).

**Blueprint dependency:** If root seed projection does not exist, land a **generic** seed/copy feature (or thinnest compatible alternative) tracked as Blueprint work with its own acceptance — not buried inside Research milestones.

**AC:** Tree present after `install research`; configs actionable; no empty skills; doctor/sync safe; ownership docs respected.

**Status:** Not started (ideation complete when this contract accepted).

### M2 — Research engine (Research System)

Orchestrator, depth assessment, planning, source triage, investigation, analyst, domain expert, skeptic, evidence verification.

**AC:** Quick + Standard paths; escalation; evidence matrix; skeptic independence.

### M3 — Knowledge engine (Research System)

Synthesizer, knowledge editor, Quick Read, publishing, html-visualize, revisit, librarian, vault-audit.

**AC:** Three publish layers; offline HTML gate; revisit minutes-scale.

### M4 — Runtime & optimization (split ownership)

| Example task | Owner |
|---|---|
| Runtime adapters / fallbacks | Blueprint generic pieces + Research System wiring |
| Parallel safeguards / recovery polish | Research System |
| Quality metrics / docs | Research System (+ Blueprint docs if CLI UX) |

Every M4 checklist item must state **Owner** + **target path**.

## 17. First execution batch (post-confirm)

1. Land this ideation pair under `docs/ideation/` (done when accepted).  
2. Do **not** create `TARGET_DIR` files until path provided.  
3. Next authorized batch: Blueprint gap spike (seed projection) + pack profile skeleton **or** M1 seed authoring per plan checkboxes.

## 18. Risks

| Risk | Mitigation |
|---|---|
| Profile ships huge vault into wrong repo | Document TARGET_DIR must be vault or empty folder; doctor warning |
| Research logic leaks into default profile | Manifest review; profile isolation tests |
| Duplicate orchestration in app | Contract §4 reuse table; ponytail review on M2 |
| Skill-naming vs research-* vocabulary | Document exceptions; skill-creator for pack registration |

## 19. Out of scope for ideation acceptance

- Implementing M1–M4 content  
- Choosing production `TARGET_DIR` path  
- Pack version bump / Homebrew release  

## 20. Sign-off

| Role | Decision |
|---|---|
| Product intent | Research System app + profile `research` install |
| Ideation location | `agent-harness-blueprint/docs/ideation/` |
| Next | User accepts ideation → plan M1 + Blueprint seed-gap work |
