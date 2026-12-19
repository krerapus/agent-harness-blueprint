# HARNESS.md

Shared execution harness for all coding agents in this repository.

This file is managed by **shared-agent-blueprints**. Project-specific agent roles and instructions stay in `AGENTS.md` / `agents.md` (and optional local overrides). When instructions conflict, follow the precedence in this file.

<!-- managed-by: shared-agent-blueprints -->
<!-- BP:CUSTOM_BANNER -->

## Precedence

1. Explicit user instructions for the current task
2. Local overrides (`AGENTS.local.md`, `CLAUDE.local.md`, `.agent-blueprint.local.yaml`, `*.local.mdc`)
3. This `HARNESS.md` (lifecycle, safety, quality gates, completion)
4. Project agent contract (`AGENTS.md` or `agents.md`) outside the managed harness reference
5. Runtime rules / skills under `.cursor/`, `.claude/`, or `.agents/`

## Harness overview

| Layer | Role |
|---|---|
<!-- BP:IF standard -->
| **Rules** | Always-on or path-scoped policy |
<!-- /BP:IF standard -->
<!-- BP:IF workflow -->
| **Commands** | Named playbooks (`/start`, `/do`, `/review`, `/commit`, forge overlays) |
<!-- /BP:IF workflow -->
<!-- BP:IF skill -->
| **Skills** | Curated multi-step procedures (`SKILL.md` + optional templates) |
<!-- /BP:IF skill -->
<!-- BP:IF memory -->
| **Memory files** | Cross-session planning, decisions, telemetry, scratch state |
<!-- /BP:IF memory -->

Canonical sources live in the **core** asset pack under `packs/core/harness/` (installed via `blueprint assets install core`). Consuming repos hold **projections** into tool-specific runtimes plus this root harness file.

## Runtime layout

After `install --runtime …`:

| Tool | Runtime root | Commands | Rules | Skills | Templates |
|---|---|---|---|---|---|
| Cursor | `.cursor/` | `.cursor/commands/` | `.cursor/rules/` | `.cursor/skills/` | `.cursor/templates/` |
| Claude Code | `.claude/` | `.claude/commands/` | `.claude/rules/` | `.claude/skills/` | `.claude/templates/` |
| Codex | `.agents/` | `.agents/commands/` | `.agents/rules/` | `.agents/skills/` | `.agents/templates/` |

<!-- BP:IF memory -->
Workflow templates (`adr`, `prd`, `prop`, `review-checklist`) stay under the runtime — they are not copied to a project-root `templates/` folder.
<!-- /BP:IF memory -->

Agents that only read root markdown still get the project contract from `AGENTS.md` / `agents.md`. Claude Code may also load `CLAUDE.md` (user-owned thin pointer).

Prefer updating the blueprint package, then `./blueprint update` (harness) and `./blueprint sync` (runtimes) — do not fork shared playbooks in-place unless you intend a local override.

## AI workflow

1. **Orient** — Read this file, then the project agent contract (`AGENTS.md` / `agents.md`), then `AGENTS.local.md` / `CLAUDE.local.md` if present, then relevant rules/skills for the task.
<!-- BP:IF workflow -->
2. **Start a task** — Run `/start` (or follow that playbook) when commands are installed. For a vague outcome without a plan, prefer `/do` when that skill is installed.
<!-- /BP:IF workflow -->
<!-- BP:IF memory -->
3. **Plan** — Keep goals and checklists truthful in `PLANNING.md` (and Requirement Contract when using `/do`).
4. **Execute in batches** — Implement, then update memory together:
   - `PLANNING.md` — checkboxes / done list
   - `DECISIONS.md` — what changed and why
   - `RUN_LOG.md` — short telemetry only
   - `HOTCACHE.md` — replace stale operational scratch
<!-- /BP:IF memory -->
<!-- BP:IF workflow -->
5. **Review / ship** — Use `/review`, `/commit`, and forge commands (`/pr`, etc.) when installed.
<!-- /BP:IF workflow -->
<!-- BP:IF memory -->
6. **Learn carefully** — Draft notes in `LEARNING.md`; promote to skills/rules only after human review. Ban repeats in `ANTI-PATTERNS.md`.
<!-- /BP:IF memory -->

<!-- BP:IF skill -->
## Skill use cases

Skills live under the active runtime (`<runtime>/skills/`). Prefer matching a skill to the task; do not dump full skill text into this file.

**Policy:** if a skill fits, enable it or ask once, then keep it for the session. Do not silently enable opt-in skills when the user may want normal prose.

| Situation | Skill | Policy |
|---|---|---|
| Vague outcome / “just do this for me” | `/do` (+ `grill-me`) | **Opt-in** (`disable-model-invocation`). Requirement discovery → confirm → Decision Engine → existing skills. Doc: pack `docs/loop-engineering.md`. |
| Multi-step fix, setup, or “what do I do next?” | `/i-have-adhd` | **Ask once:** “Enable ADHD-friendly output for this session?” Opt-in only (`disable-model-invocation`). Off: `stop adhd mode` / `normal mode`. |
| Implement, fix, refactor, or choose a library | `/ponytail` | **Prefer on coding tasks** (or ask once). Levels: `lite` \| `full` (default) \| `ultra`. Off: `stop ponytail` / `normal mode`. |
| Diff feels bloated / over-engineered | `/ponytail-review` | **Suggest after implementation** before ship. |
| Whole-repo complexity hunt | `/ponytail-audit` | **Ask before** a large standalone audit. **Exception:** when `/refactor-code` is active, run audit first for discovery (no separate ask). |
| Deferred `ponytail:` shortcuts piling up | `/ponytail-debt` | Suggest when harvesting “later” notes. |
| Need ponytail command cheat sheet | `/ponytail-help` | On request. |
| Executing / updating `PLANNING.md` batches | `task-execution` | Use when work must leave PLANNING / DECISIONS / RUN_LOG breadcrumbs. |
| Reading or updating memory layers | `context-recall` | Use when memory files drive the session. |
| Docs IA / README split | `docs-style` | Opt-in / explicit invoke. |
| Creating or tuning a skill | `skill-creator` | Opt-in / explicit invoke. |
| Generate Testiny QA CSV for a change | `generate-test-cases` | Opt-in / explicit invoke (`disable-model-invocation`). Writes `.testiny/testcases-<JIRA>.csv`. |
| Sync OpenAPI YAML / API response examples with routers | `update-api-docs` | Prefer when `app/routers/` or `docs/api/openapi.yaml` changes; or when asked to refresh swagger/OpenAPI/examples. |
| Simplify / dedupe / modularity refactor | `refactor-code` + `/ponytail-audit` + `/ponytail` | **Required order:** when `/refactor-code` is invoked, (1) run `/ponytail-audit` first for discovery, (2) enable `/ponytail` (default `full`), then propose increments. Prefer `/ponytail-review` on the resulting diff. Do not run refactor-code alone. |
| Build or fix test-first | `/practice-tdd` | Prefer when user asks for TDD / red-green-refactor; agree seams first. Optional: `generate-test-cases` for QA CSV. |
| Hard bug / perf diagnosis | `/diagnose-bugs` | Prefer when debugging without a clear repro; build a red feedback loop before hypothesising. |
| Review branch/PR vs standards + spec | `/review-diff` | Prefer for two-axis Standards/Spec review since a fixed point; Spec from `PLANNING.md` / user path / PR. May suggest `/ponytail-review` after. |
| Design deep modules / seams | `/design-modules` | Prefer when shaping interfaces, deepening shallow modules, or naming seams; complements `/ponytail`. |
| Merge/rebase conflicts in progress | `/resolve-merge-conflicts` | Prefer when conflicts block progress; finish the operation (no `--abort` unless asked). |
| Cited research into the repo | `/research-topic` | Prefer when answering a design/tech question with primary sources filed as Markdown. |
| Find project docs before implementing | `discover-knowledge` | Prefer before meaningful implementation; targeted SoT summary. Policy: `knowledge-management` rule. |
| Assess doc conventions / onboard | `assess-knowledge` | First use or reassessment; Suggest First; Accept/Reject/Defer; never block work on formatting. |
| Draft docs after meaningful change | `update-knowledge` | After doc-impact check; prefer update over duplicate; awaiting review until accepted. |
| Verify proposed doc changes | `review-knowledge` | Before treating important knowledge as accepted. |
| Full knowledge lifecycle | `manage-knowledge` | onboard assess → discover → impact → update → review → selective memory pointers. |
| Throwaway HTML/UI prototype | `/build-prototype` | Prefer when exploring logic/UX options before production code. |
| Multi-session tutoring / learn a topic | `/teach-topic` | **Opt-in** (`disable-model-invocation`). Uses a dedicated teaching workspace (`MISSION.md`, `lessons/`, …) — not Blueprint `PLANNING.md` / `LEARNING.md`. |
| Prepare a project before other work | `/init-project` | **Opt-in** (`disable-model-invocation`). Writes `ARCHITECTURE.md`, then `CREDENTIALS.md`. Assessment only. |

Pairing: `/ponytail` shrinks what you build; `/i-have-adhd` shapes how replies are written. Suggest both when a coding task is also multi-step and easy to lose track of — still ask before enabling ADHD mode.

**Required:** `/refactor-code` ⇒ `/ponytail-audit` (discover first) then `/ponytail` (always). Skip audit only if the user explicitly opts out. If refactor-code is invoked without ponytail, enable ponytail for the session (or ask once, then enable) before proposing edits.
<!-- /BP:IF skill -->

<!-- BP:IF memory -->
## Memory harness

| File | Role |
|---|---|
| `PLANNING.md` | Goals and task checklists |
| `DECISIONS.md` | Why logs |
| `RUN_LOG.md` | Execution telemetry only |
| `HOTCACHE.md` | Short-lived operational state |
| `LEARNING.md` | Candidate insights |
| `ANTI-PATTERNS.md` | High-confidence safety bans |
| `ARCHITECTURE.md` | Stable design (never auto-reset) |
| `CREDENTIALS.md` | Credential assessment from `/init-project` (never auto-reset) |

Install/sync never overwrites these once they exist. `/start` may reset **content** of task-scoped files from skill templates; it must not reset `ARCHITECTURE.md`, `CREDENTIALS.md`, or installed skill trees.
<!-- /BP:IF memory -->

## Execution lifecycle

1. **Orient** — Read this file, then the project agent contract, then local overrides and relevant rules/skills.
2. **Plan** — Keep goals and checklists truthful before large or multi-step work.
3. **Implement** — Prefer existing project patterns; make the smallest change that satisfies the task.
4. **Verify** — Run the checks this repo expects (lint, tests, typecheck, smoke) for the change surface.
5. **Review** — Self-review against quality gates below before claiming done.
6. **Complete** — Only mark work complete when completion criteria are met.

## Planning rules

- Prefer a short written plan for multi-file or behavioral changes.
<!-- BP:IF memory -->
- If the repo uses `PLANNING.md`, keep checklists accurate (`[x]` / `[ ]`) and update `## ✅ Done` when used.
<!-- /BP:IF memory -->
- Do not expand scope beyond the requested outcome without confirmation.

## Implementation workflow

- Read related code before editing.
- Keep handlers/routes thin when the project uses that pattern; put business logic in services.
- Avoid drive-by refactors and unrelated file churn.
- Match existing naming, layout, and formatting conventions.
<!-- BP:IF memory -->
- After each coherent batch, update planning / decisions / run-log together when those memory files are in use.
<!-- /BP:IF memory -->

## Quality gates

- Changes must be consistent with existing architecture and style.
- Public contracts (API, CLI, docs consumers rely on) stay backward compatible unless the task explicitly changes them.
- No secrets, credentials, or environment-impacting defaults committed.
- Managed blueprint markers and user-owned content outside those markers must both be respected.

## Review requirements

Before finishing:

- Diff is scoped to the task
- Error paths and edge cases are handled
- User-facing messages are clear and safe
- Docs that describe changed behavior are updated when required

## Testing requirements

- Add or update tests for changed behavior when the repo has a test suite.
- Prefer focused unit tests plus targeted integration/smoke coverage for CLI or external boundaries.
- Do not claim tests passed unless they were run (or explain why they could not be).

## Logging rules

- Log enough context to debug failures; keep user-facing errors concise.
- Do not log secrets.
<!-- BP:IF memory -->
- When using memory telemetry (`RUN_LOG.md`), keep rows short and factual — no reflections.
<!-- /BP:IF memory -->

## Safety constraints

- Never run destructive, irreversible, or environment-impacting commands without explicit confirmation.
- Prefer dry-run, preview, backup, and reversible strategies.
- Do not rewrite git history, force-push shared branches, or mass-delete without an explicit request.
- Do not apply production schema migrations or production deploys automatically.

## Do

- Follow existing project patterns; prefer composition over inventing architecture
- Keep handlers/routes thin when the project uses that pattern
<!-- BP:IF memory -->
- Update planning, decisions, and run-log together after execution batches
<!-- /BP:IF memory -->
- Confirm before destructive Git, DB, infra, credential, or mass-refactor operations

## Don't

- Skip `install` and invent a parallel agent layout
- Treat forge (GitHub vs GitLab) or stack rules as universal unless this repo installed them
<!-- BP:IF memory -->
- Store reflections in `RUN_LOG.md` or promote every `LEARNING.md` note into a rule without review
<!-- /BP:IF memory -->
- Commit secrets into `.agent-blueprint.yaml` or playbooks

## Completion criteria

Work is complete only when:

1. The requested outcome is implemented
2. Relevant quality gates and tests for the change are satisfied
3. Required docs / memory tracking files for this repo are updated
4. No known regressions were introduced in the touched surface
5. Remaining risks or follow-ups are stated clearly when relevant
