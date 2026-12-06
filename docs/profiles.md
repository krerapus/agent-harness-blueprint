# Blueprint profiles

Profiles (also called blueprints) are the TUI choices when you run `blueprint install`. They share the same core harness and differ by **extra commands, skills, templates, and (for research) vault seed**.

Canonical pack copy: [`assets-blueprint/docs/profiles.md`](https://github.com/krerapus/assets-blueprint/blob/master/docs/profiles.md).

```text
default
├── engineering  (+ optional --overlay gitlab)
├── product
└── research     (+ vault seed into TARGET_DIR)
```

| Profile | Best for | Extra vs `default` |
|---|---|---|
| **`default`** | Any repo / general use | `/start`, `/review`, safety + task-execution, memory templates, base skills |
| **`engineering`** | Day-to-day coding | `/commit`, `refactor-code`, review prompt, ADR; optional GitLab overlay |
| **`product`** | Early product / discovery | PRD + ADR templates (renamed from `startup`; alias still works) |
| **`research`** | Research vault | Root vault seed (`seed:`); research skills deferred to M1 |

## Switch after install

```bash
blueprint switch product --target /path/to/repo
blueprint switch research --target /path/to/vault
blueprint switch engineering --overlay gitlab --target /path/to/repo
```

Or in the interactive menu: **6) switch**. Runtimes and skill-mode come from `.agent-blueprint.yaml` unless you pass flags. `sync` / `update` keep the current profile.

Switch removes previous profile **Blueprint-managed exclusive extras** only (never user customs; never research vault seed trees).
