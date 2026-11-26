# PRD — Runtime-Agnostic Multi-Agent Research System

| Field | Value |
|---|---|
| ID | REQ-research-system-2026-11-09 |
| Status | Draft (ideation) |
| Owners | Research System (application) · Blueprint (install / generic harness only) |
| Ideation SoT | `agent-harness-blueprint/docs/ideation/` |
| Related | [research-system-implementation-contract.md](./research-system-implementation-contract.md) |

## Summary

Build a **Research System application** whose persistent knowledge lives in an Obsidian Markdown vault. Users install it with Blueprint via a new profile **`research`**: `blueprint install research` / `blueprint switch research` projects Research Vault infrastructure and Research System skills into `TARGET_DIR` (an Obsidian vault or an empty folder). Blueprint remains a reusable, runtime-agnostic multi-agent harness and **install tool** — not the Research product.

Primary objective is **not** volume of research docs. Objective is transforming interesting information into **reliable, understandable, reusable knowledge** people want to revisit.

## Problem

- Captures pile up without triage, evidence, or publish discipline.
- Single-chat research loses state; conclusions lack citations and revisit paths.
- Vendor-locked research stacks (e.g. Copilot-specific) do not travel across Cursor / Claude Code / Codex-style runtimes.
- Blueprint already provides harness primitives (`task-execution`, memory, skills, quality gates, `research-topic`) but does **not** own vault schemas, research depth policy, or HTML learning workflows.

## Goals

1. Capture interesting items without interrupting workflow (`raw/`).
2. Human-controlled promotion to approved `sources/`.
3. One-command research request with specialized multi-agent investigation.
4. Adaptive depth (Quick / Standard / Deep) with escalation rules.
5. Evidence-backed findings; skeptic review independent of the researcher.
6. Publish layers: Quick Read → optional standalone HTML learning → deep Report.
7. Revisit in minutes without rereading full reports.
8. Operate on any Blueprint-supported runtime without Copilot V4 or vendor lock-in.
9. Deliver via Blueprint profile **`research`** into `TARGET_DIR`.

## Non-goals

- Replacing Blueprint core or treating Research System milestones as Blueprint product milestones.
- Putting research-domain schemas/prompts/workflows into generic Blueprint harness defaults (`default` profile).
- Silent expansion of Blueprint core to avoid app-side work.
- Mandatory spaced repetition for every note.
- Decorative HTML / agent count as success metrics.
- Replacing the existing pack skill `research-topic` (light cited research into a code repo); the Research System may complement it.

## Ownership boundaries

### Blueprint owns (reusable)

- Generic agent orchestration and delegation
- Agent / skill contracts and projection into runtimes
- Generic workflow execution and state mechanisms
- Planning / task coordination / memory files
- Runtime adapters and execution abstractions
- Generic quality gates, validation, recovery
- **Install / sync / switch / doctor** tooling
- Profile packaging mechanism that can project declared seed + skills into `TARGET_DIR`

### Research System owns (application)

- Research workflows and domain logic
- Research-specific agent roles and instructions
- Adaptive depth assessment content
- Source discovery, triage, evidence verification
- Analysis, synthesis, knowledge writing
- Obsidian vault structure and knowledge schemas
- Templates, approval/publishing policies
- HTML learning materials and revisit workflows
- Content under `TARGET_DIR` after install (canonical SoT)

### Packaging rule

The **`research` profile** in the assets pack is the **distribution vehicle** for Research System fundamentals (vault seed + research skills). That is application content shipped *through* Blueprint install — it must not leak into `default` / `engineering` / `product` profiles or generic harness defaults.

When a required capability is **generic** and missing, propose a separate Blueprint enhancement PRD under this same `docs/ideation/` tree. When **application-specific**, implement only in Research System / `research` profile seed.

## Users & workflows

| Actor | Needs |
|---|---|
| Knowledge worker | Capture → decide → research → learn → revisit |
| Technical researcher | Deep evidence, skeptic review, open questions |
| Vault maintainer | Indexes, duplicates, freshness, audit |

### Happy path

1. `blueprint install research --runtime <…> --target TARGET_DIR` (or switch to `research` on an existing install).
2. Capture URL/idea into `raw/_inbox/`.
3. Triage → human approve → `sources/` with stable Source ID.
4. Research request → knowledge discovery → depth assessment → plan → investigate → verify → analyze → synthesize → write.
5. Human publish approval → indexes/logs update.
6. Revisit via Quick Read / HTML / Report as needed.

## System architecture (logical)

```text
User ──► Blueprint CLI (install/switch/sync)
            │
            ▼
     TARGET_DIR Research Vault (SoT)
            │
            ├── _config/     policies, schemas, agent role contracts
            ├── raw/ → sources/
            ├── research/active|completed/
            ├── knowledge/ + indexes/ + logs/ + templates/
            └── skills/ + runtime projections (.cursor|.claude|.agents)
                        ▲
                        │ invoke
            Specialized roles (orchestrator, researcher, analyst, …)
            coordinated by task files + Blueprint task-execution/memory
```

### Fixed decisions

| Decision | Requirement |
|---|---|
| Agent architecture | Specialized multi-agent |
| Research depth | Adaptive (Quick / Standard / Deep) |
| File approval | Hybrid (Auto / Review / Publish) |
| Runtime | Runtime-agnostic |
| Primary storage | Obsidian Markdown vault |
| Research output | Human-readable knowledge |
| Learning output | Standalone HTML |
| Orchestration | Task-based coordination |
| Source of truth | Obsidian vault |
| Delivery | Blueprint profile `research` → `TARGET_DIR` |

### Architecture principles

1. Research before writing.  
2. Evidence before conclusions.  
3. Reuse existing knowledge before external research.  
4. Clear agent responsibilities + explicit I/O contracts.  
5. Research artifacts ≠ canonical knowledge until publish.  
6. Source traceability always.  
7. Human readability is a quality requirement.  
8. Avoid unnecessary depth and agent spawning.  
9. Never depend on one AI runtime.

## Agent responsibilities (logical roles)

| Role | Responsibility |
|---|---|
| Research Orchestrator | Request understanding, depth, plan, delegate, track, publish gates |
| Researcher | External/primary sources, claims, citations, limitations |
| Analyst | Compare, patterns, trade-offs, structured analysis |
| Domain Expert | Specialized mechanisms and architectural implications |
| Skeptic / Reviewer | Independent challenge, credibility, contradictions, uncertainty |
| Synthesizer | Merge findings, resolve overlap, coherent explanation |
| Knowledge Editor | Reports, progressive disclosure, Quick Read, HTML prep |
| Librarian | Metadata, indexes, duplicates, wikilinks, queues, audit |

Roles are logical; parallel agents only when independence helps.

## Research lifecycle

```text
CAPTURE → TRIAGE → SOURCE APPROVAL → RESEARCH REQUEST → KNOWLEDGE DISCOVERY
 → DEPTH ASSESSMENT → RESEARCH PLANNING → INVESTIGATION → EVIDENCE VERIFICATION
 → ANALYSIS → SYNTHESIS → KNOWLEDGE WRITING → QUALITY REVIEW
 → HUMAN PUBLISH APPROVAL → PUBLISH → REVISIT
```

Each stage: input, responsible role, output, completion criteria, failure conditions, next state. Persistent Markdown state — chat is not SoT.

### Adaptive depth

| Level | Shape |
|---|---|
| Quick | 1 researcher + reviewer/analyst; few sources; concise |
| Standard | 2–3 researchers + analyst + skeptic; evidence matrix |
| Deep | 3–5 researchers + domain expert as needed + analyst + skeptic; cross-validation |

Scoring inputs: topic complexity, decision impact, evidence uncertainty, existing knowledge gap. Escalation allowed when new evidence justifies it. Details in vault `_config/ADAPTIVE_DEPTH.md`.

### Hybrid approval

| Zone | Examples |
|---|---|
| Auto | Workspace creation, findings, drafts, temp HTML |
| Review | raw→sources, edit canonical knowledge, merge duplicates |
| Publish | Final publish, learning materials, destructive ops, global config |

### Publishing layers

1. **Quick Read** (`QUICK_READ.md`) — 1–2 minutes.  
2. **Visual learning** (`learning/index.html`) — optional educational HTML (not dumb MD→HTML).  
3. **Deep reference** (`REPORT.md`) — full reference, not mandatory reading.

## Runtime portability

- Shared skills = portable Markdown.  
- Runtime adapter contract: invoke, I/O, tools, permissions, status, errors.  
- Adapters only for runtimes Blueprint already supports.  
- Fallback: sequential / independent sessions if background subagents unavailable.  
- No vendor model names in core research logic.

## Success criteria (system complete)

User can: capture → decide worth researching → start research → multi-angle investigation → evidence-backed findings → Quick Read → optional HTML learn → deep reference when needed → approve publish → revisit without full report reread — **without Copilot V4**.

Optimize for knowledge quality, learning experience, and long-term usability.

## Milestones (ownership)

| Milestone | Owner | Intent |
|---|---|---|
| M1 Foundation | Research System (+ Blueprint only if generic seed projection missing) | Vault tree, configs, role contracts, templates, workflow/state, approval, output contracts, complete skills |
| M2 Research engine | Research System | Orchestrator, depth, planning, triage, investigate, analyze, skeptic, evidence |
| M3 Knowledge engine | Research System | Synthesize, write, Quick Read, publish, HTML visualize, revisit, librarian, audit |
| M4 Runtime & optimization | Split per task | Adapters, fallbacks, recovery, parallel safeguards, metrics, docs |

Blueprint must **not** treat M1–M3 as Blueprint product milestones. M4 tasks must name owner + target repo/dir.

## Acceptance criteria (this ideation)

- [x] PRD exists under `agent-harness-blueprint/docs/ideation/`
- [x] Implementation Contract exists alongside this PRD
- [x] Ownership + profile `research` delivery model documented
- [x] Capability gaps vs current Blueprint projection called out for separate tracking

## Open questions

- Concrete first `TARGET_DIR` path for M1 smoke (deferred until M1 authorization).
- Exact pack layout for vault seed vs runtime skills (resolved in Implementation Contract).
- Whether generic “root seed projection” is a Blueprint enhancement (likely yes — see contract).
