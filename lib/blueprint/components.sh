# Custom install depth — component resolve, plan, project.
# shellcheck shell=bash

# Globals set by CLI / write_state:
#   INSTALL_DEPTH=standards|harness|custom
#   COMP_STANDARD COMP_SKILL COMP_WORKFLOW COMP_MEMORY  (0|1) — desired installed set after plan
#   COMP_SEED=0|1  (research custom only)
#   COMPONENTS_SET=1 when --components or interactive custom selection ran

components_meta_path() {
  if [[ -f "${PACKAGE_ROOT}/install_components.yaml" ]]; then
    echo "${PACKAGE_ROOT}/install_components.yaml"
    return 0
  fi
  echo ""
}

# List component ids in stable order.
components_all_ids() {
  printf '%s\n' standard skill workflow memory
}

components_validate_id() {
  case "$1" in
    standard|skill|workflow|memory) return 0 ;;
    *) return 1 ;;
  esac
}

# Parse --components csv into COMP_* (selected intent before dep resolve).
components_parse_csv() {
  local csv="$1"
  local part
  COMP_STANDARD=0
  COMP_SKILL=0
  COMP_WORKFLOW=0
  COMP_MEMORY=0
  IFS=',' read -ra _comp_parts <<< "$csv"
  for part in "${_comp_parts[@]}"; do
    part="$(printf '%s' "$part" | tr '[:upper:]' '[:lower:]' | sed -e 's/^[[:space:]]*//' -e 's/[[:space:]]*$//')"
    [[ -z "$part" ]] && continue
    if ! components_validate_id "$part"; then
      echo "unknown component: $part (standard|skill|workflow|memory)" >&2
      return 1
    fi
    case "$part" in
      standard) COMP_STANDARD=1 ;;
      skill) COMP_SKILL=1 ;;
      workflow) COMP_WORKFLOW=1 ;;
      memory) COMP_MEMORY=1 ;;
    esac
  done
  if [[ "$COMP_STANDARD$COMP_SKILL$COMP_WORKFLOW$COMP_MEMORY" == "0000" ]]; then
    echo "error: --components must list at least one of standard,skill,workflow,memory" >&2
    return 1
  fi
  return 0
}

# Read installed component flags from state file into OUT_* vars.
components_read_state() {
  local state="$1"
  OUT_COMP_STANDARD=0
  OUT_COMP_SKILL=0
  OUT_COMP_WORKFLOW=0
  OUT_COMP_MEMORY=0
  OUT_DEPTH=""
  OUT_COMP_SEED=0
  [[ -f "$state" ]] || return 0
  OUT_DEPTH="$(read_state_field "$state" depth "")"
  local line key val
  while IFS= read -r line || [[ -n "$line" ]]; do
    case "$line" in
      '  standard:'*)
        val="$(echo "$line" | awk '{print $2}')"
        [[ "$val" == "true" ]] && OUT_COMP_STANDARD=1
        ;;
      '  skill:'*)
        val="$(echo "$line" | awk '{print $2}')"
        [[ "$val" == "true" ]] && OUT_COMP_SKILL=1
        ;;
      '  workflow:'*)
        val="$(echo "$line" | awk '{print $2}')"
        [[ "$val" == "true" ]] && OUT_COMP_WORKFLOW=1
        ;;
      '  memory:'*)
        val="$(echo "$line" | awk '{print $2}')"
        [[ "$val" == "true" ]] && OUT_COMP_MEMORY=1
        ;;
      '  seed:'*)
        val="$(echo "$line" | awk '{print $2}')"
        [[ "$val" == "true" ]] && OUT_COMP_SEED=1
        ;;
    esac
  done < "$state"
}

# Infer depth/components for legacy state (no depth field).
components_infer_legacy() {
  local dest_root="$1"
  OUT_DEPTH=""
  OUT_COMP_STANDARD=0
  OUT_COMP_SKILL=0
  OUT_COMP_WORKFLOW=0
  OUT_COMP_MEMORY=0
  local state="${dest_root}/${STATE_FILE:-.agent-blueprint.yaml}"
  [[ -f "$state" ]] || return 0
  components_read_state "$state"
  if [[ -n "$OUT_DEPTH" ]]; then
    return 0
  fi
  # Heuristic: any runtime skills dir with content → harness-like
  local rt has_skills=0 has_rules=0 has_cmds=0 has_mem=0
  for rt in .cursor .claude .agents; do
    if [[ -d "${dest_root}/${rt}/skills" ]] && find "${dest_root}/${rt}/skills" -mindepth 1 -maxdepth 1 -type d 2>/dev/null | head -1 | grep -q .; then
      has_skills=1
    fi
    if [[ -d "${dest_root}/${rt}/rules" ]] && find "${dest_root}/${rt}/rules" -mindepth 1 -maxdepth 1 -type f 2>/dev/null | head -1 | grep -q .; then
      has_rules=1
    fi
    if [[ -d "${dest_root}/${rt}/commands" ]] && find "${dest_root}/${rt}/commands" -mindepth 1 -maxdepth 1 -type f 2>/dev/null | head -1 | grep -q .; then
      has_cmds=1
    fi
  done
  [[ -f "${dest_root}/PLANNING.md" || -f "${dest_root}/DECISIONS.md" ]] && has_mem=1
  if [[ "$has_skills" -eq 1 ]]; then
    OUT_DEPTH="harness"
    OUT_COMP_STANDARD=1
    OUT_COMP_SKILL=1
    OUT_COMP_WORKFLOW=1
    OUT_COMP_MEMORY=1
  elif [[ "$has_rules" -eq 1 || "$has_cmds" -eq 1 ]]; then
    OUT_DEPTH="standards"
    OUT_COMP_STANDARD=1
    OUT_COMP_WORKFLOW=1
    OUT_COMP_SKILL=0
    OUT_COMP_MEMORY="$has_mem"
  fi
}

# Resolve hard deps into COMP_* (mutates). Prints required additions to stderr via emit_info if available.
components_apply_hard_deps() {
  local added=0
  if [[ "$COMP_SKILL" -eq 1 && "$COMP_STANDARD" -eq 0 ]]; then
    COMP_STANDARD=1
    added=1
    if declare -F emit_info >/dev/null 2>&1; then
      emit_info "dependency: skill requires standard — adding standard"
    else
      echo "dependency: skill requires standard — adding standard" >&2
    fi
  fi
  if [[ "$COMP_WORKFLOW" -eq 1 && "$COMP_STANDARD" -eq 0 ]]; then
    COMP_STANDARD=1
    added=1
    if declare -F emit_info >/dev/null 2>&1; then
      emit_info "dependency: workflow requires standard — adding standard"
    else
      echo "dependency: workflow requires standard — adding standard" >&2
    fi
  fi
  return 0
}

# Friendly label for UI (internal ids stay standard|skill|workflow|memory).
components_label() {
  case "${1:-}" in
    standard) echo "rules" ;;
    skill) echo "skills" ;;
    workflow) echo "commands" ;;
    memory) echo "memory" ;;
    *) echo "${1:-}" ;;
  esac
}

# Print soft-recommended component ids (one per line) not yet selected.
components_soft_dep_ids() {
  local saw_memory=0
  if [[ "$COMP_SKILL" -eq 1 && "$COMP_MEMORY" -eq 0 ]]; then
    echo "memory"
    saw_memory=1
  fi
  if [[ "$COMP_WORKFLOW" -eq 1 && "$COMP_SKILL" -eq 0 ]]; then
    echo "skill"
  fi
  if [[ "$COMP_WORKFLOW" -eq 1 && "$COMP_MEMORY" -eq 0 && "$saw_memory" -eq 0 ]]; then
    echo "memory"
  fi
}

# Soft dep warnings (non-interactive). Does not auto-add.
components_warn_soft_deps() {
  local r
  while IFS= read -r r; do
    [[ -n "$r" ]] || continue
    if declare -F emit_warning >/dev/null 2>&1; then
      emit_warning "recommended: $(components_label "$r")"
    else
      echo "warn: recommended component $r not selected" >&2
    fi
  done < <(components_soft_dep_ids)
}

# Interactive: one prompt for all soft recommendations (TTY only).
components_confirm_soft_deps() {
  [[ -t 0 && -t 1 ]] || return 0
  local -a recs=()
  local r
  while IFS= read -r r; do
    [[ -n "$r" ]] || continue
    recs+=("$r")
  done < <(components_soft_dep_ids)
  [[ ${#recs[@]} -eq 0 ]] && return 0
  local -a labels=()
  for r in "${recs[@]}"; do
    labels+=("$(components_label "$r")")
  done
  local ans
  printf 'Also add recommended (%s)? [y/N] ' "$(components_join_labels "${labels[@]}")" >&2
  read -r ans || true
  case "$ans" in
    y|Y|yes|YES)
      for r in "${recs[@]}"; do
        case "$r" in
          skill) COMP_SKILL=1 ;;
          memory) COMP_MEMORY=1 ;;
        esac
      done
      components_apply_hard_deps
      ;;
  esac
}

# Join words with ", " (bash "${arr[*]}" only uses first IFS char).
components_join_labels() {
  local out="" item
  for item in "$@"; do
    [[ -n "$out" ]] && out+=", "
    out+="$item"
  done
  printf '%s' "$out"
}

# Compact plan: what will be added / already present.
components_print_plan() {
  local id want have
  local -a will=() already=()
  for id in standard skill workflow memory; do
    want=0
    have=0
    case "$id" in
      standard) want=$COMP_STANDARD; have=${OUT_COMP_STANDARD:-0} ;;
      skill) want=$COMP_SKILL; have=${OUT_COMP_SKILL:-0} ;;
      workflow) want=$COMP_WORKFLOW; have=${OUT_COMP_WORKFLOW:-0} ;;
      memory) want=$COMP_MEMORY; have=${OUT_COMP_MEMORY:-0} ;;
    esac
    if [[ "$have" -eq 1 ]]; then
      already+=("$(components_label "$id")")
    elif [[ "$want" -eq 1 ]]; then
      will+=("$(components_label "$id")")
    fi
  done
  if [[ ${#will[@]} -eq 0 ]]; then
    echo "Plan: nothing new to install"
  else
    echo "Plan: add $(components_join_labels "${will[@]}")"
  fi
  if [[ ${#already[@]} -gt 0 ]]; then
    echo "Already: $(components_join_labels "${already[@]}")"
  fi
}

# Map picker tokens (1|rules|standard|…) to canonical component ids CSV.
components_normalize_picker_input() {
  local raw="$1"
  raw="$(printf '%s' "$raw" | tr '[:upper:]' '[:lower:]' | tr ' ' ',')"
  local part out=()
  IFS=',' read -ra _picker_parts <<< "$raw"
  for part in "${_picker_parts[@]}"; do
    part="$(printf '%s' "$part" | sed -e 's/^[[:space:]]*//' -e 's/[[:space:]]*$//')"
    [[ -z "$part" ]] && continue
    case "$part" in
      1|standard|rules|rule) out+=("standard") ;;
      2|skill|skills) out+=("skill") ;;
      3|workflow|workflows|command|commands) out+=("workflow") ;;
      4|memory|memories) out+=("memory") ;;
      *)
        echo "unknown component: $part (1-4 or rules|skills|commands|memory)" >&2
        return 1
        ;;
    esac
  done
  if [[ ${#out[@]} -eq 0 ]]; then
    echo "error: pick at least one component" >&2
    return 1
  fi
  local IFS=','
  echo "${out[*]}"
}

# Merge desired COMP_* with already installed (additive final state).
components_merge_installed() {
  if [[ "${OUT_COMP_STANDARD:-0}" -eq 1 ]]; then COMP_STANDARD=1; fi
  if [[ "${OUT_COMP_SKILL:-0}" -eq 1 ]]; then COMP_SKILL=1; fi
  if [[ "${OUT_COMP_WORKFLOW:-0}" -eq 1 ]]; then COMP_WORKFLOW=1; fi
  if [[ "${OUT_COMP_MEMORY:-0}" -eq 1 ]]; then COMP_MEMORY=1; fi
  return 0
}

# Whether component needs projecting this run (desired and not yet installed).
components_needs_project() {
  local id="$1"
  case "$id" in
    standard) [[ "$COMP_STANDARD" -eq 1 && "${OUT_COMP_STANDARD:-0}" -eq 0 ]] ;;
    skill) [[ "$COMP_SKILL" -eq 1 && "${OUT_COMP_SKILL:-0}" -eq 0 ]] ;;
    workflow) [[ "$COMP_WORKFLOW" -eq 1 && "${OUT_COMP_WORKFLOW:-0}" -eq 0 ]] ;;
    memory) [[ "$COMP_MEMORY" -eq 1 && "${OUT_COMP_MEMORY:-0}" -eq 0 ]] ;;
    *) return 1 ;;
  esac
}

# Resolve profile harness list (skills|rules|commands) following extends. Requires python3.
profile_harness_list() {
  local bp_name="$1"
  local kind="$2"
  python3 - "$PACKAGE_ROOT" "$bp_name" "$kind" <<'PY'
import sys
from pathlib import Path

root = Path(sys.argv[1])
name = sys.argv[2]
kind = sys.argv[3]  # skills | rules | commands
bp_root = root / "blueprints"

def load_yaml_lists(path: Path):
    """Minimal parse: collect sequence items under includes.harness.<kind>."""
    text = path.read_text(encoding="utf-8")
    extends = None
    items = []
    lines = text.splitlines()
    i = 0
    in_includes = in_harness = in_kind = False
    kind_indent = None
    while i < len(lines):
        line = lines[i]
        raw = line.rstrip()
        if not raw.strip() or raw.lstrip().startswith("#"):
            i += 1
            continue
        if raw.startswith("extends:"):
            val = raw.split(":", 1)[1].strip()
            extends = None if val in ("null", "~", "") else val
            i += 1
            continue
        if raw == "includes:":
            in_includes = True
            in_harness = in_kind = False
            i += 1
            continue
        if in_includes and raw.strip() == "harness:":
            in_harness = True
            in_kind = False
            i += 1
            continue
        if in_harness and raw.strip() == f"{kind}:":
            in_kind = True
            kind_indent = len(raw) - len(raw.lstrip())
            i += 1
            continue
        if in_kind:
            indent = len(raw) - len(raw.lstrip())
            if raw.lstrip().startswith("- ") and indent > kind_indent:
                items.append(raw.lstrip()[2:].strip())
                i += 1
                continue
            if indent <= kind_indent and not raw.lstrip().startswith("-"):
                in_kind = False
                # fall through to re-process
                continue
        if in_includes and not raw.startswith(" ") and not raw.startswith("\t"):
            in_includes = in_harness = in_kind = False
        i += 1
    return extends, items

seen = set()
order = []

def walk(n):
    path = bp_root / n / "blueprint.yaml"
    if not path.is_file():
        return
    extends, items = load_yaml_lists(path)
    if extends:
        walk(extends)
    for it in items:
        if it not in seen:
            seen.add(it)
            order.append(it)

walk(name)
for it in order:
    print(it)
PY
}

# Fallback lists when python/profile missing.
profile_skills_or_all() {
  local bp="$1"
  local list
  if list="$(profile_harness_list "$bp" skills 2>/dev/null)" && [[ -n "$list" ]]; then
    printf '%s\n' "$list"
  else
    package_skill_names
  fi
}

profile_rules_or_all() {
  local bp="$1"
  local list
  if list="$(profile_harness_list "$bp" rules 2>/dev/null)" && [[ -n "$list" ]]; then
    printf '%s\n' "$list"
  else
    package_rule_names
  fi
}

profile_commands_or_default() {
  local bp="$1"
  local list
  if list="$(profile_harness_list "$bp" commands 2>/dev/null)" && [[ -n "$list" ]]; then
    printf '%s\n' "$list"
  else
    printf '%s\n' start.md review.md
  fi
  # engineering extras not always in yaml merge for commit — ensure when profile is engineering
  if [[ "$(canonicalize_blueprint "$bp")" == "engineering" ]]; then
    printf '%s\n' commit.md
  fi
}

# Project one component into dest for all runtimes in csv.
components_project() {
  local dest_root="$1"
  local runtimes="$2"
  local id="$3"
  local bp="${BLUEPRINT:-default}"
  local rt rt_root base name

  case "$id" in
    standard)
      for rt in $runtimes; do
        rt_root="$(runtime_root_name "$rt")"
        base="${dest_root}/${rt_root}"
        mkdir -p "${base}/rules"
        while IFS= read -r name; do
          [[ -z "$name" ]] && continue
          local dest_name="$name"
          if runtime_projects_md_rules "$rt"; then
            dest_name="${name%.mdc}.md"
          fi
          if [[ -f "${PACKAGE_ROOT}/harness/rules/${name}" ]]; then
            copy_file "${PACKAGE_ROOT}/harness/rules/${name}" "${base}/rules/${dest_name}"
          fi
        done < <(profile_rules_or_all "$bp") || true
      done
      ;;
    skill)
      for rt in $runtimes; do
        rt_root="$(runtime_root_name "$rt")"
        base="${dest_root}/${rt_root}/skills"
        mkdir -p "$base"
        while IFS= read -r name; do
          [[ -z "$name" ]] && continue
          if [[ -d "${PACKAGE_ROOT}/harness/skills/${name}" ]]; then
            mkdir -p "${base}/${name}"
            local f rel
            # shellcheck disable=SC2044
            for f in $(find "${PACKAGE_ROOT}/harness/skills/${name}" -type f); do
              rel="${f#"${PACKAGE_ROOT}/harness/skills/${name}/"}"
              copy_file "$f" "${base}/${name}/${rel}"
            done
          fi
        done < <(profile_skills_or_all "$bp") || true
      done
      ;;
    workflow)
      for rt in $runtimes; do
        rt_root="$(runtime_root_name "$rt")"
        base="${dest_root}/${rt_root}/commands"
        mkdir -p "$base"
        while IFS= read -r name; do
          [[ -z "$name" ]] && continue
          if [[ -f "${PACKAGE_ROOT}/harness/commands/${name}" ]]; then
            copy_file "${PACKAGE_ROOT}/harness/commands/${name}" "${base}/${name}"
          fi
        done < <(profile_commands_or_default "$bp" | awk 'NF && !seen[$0]++') || true
        if [[ "${OVERLAY:-}" == "gitlab" ]]; then
          install_gitlab_overlay_into "$base"
        fi
      done
      ;;
    memory)
      install_memory_templates_if_absent "$dest_root"
      for rt in $runtimes; do
        rt_root="$(runtime_root_name "$rt")"
        local rt_templates="${dest_root}/${rt_root}/templates"
        mkdir -p "$rt_templates"
        copy_file "${PACKAGE_ROOT}/templates/review-checklist.md" "${rt_templates}/review-checklist.md"
        copy_file "${PACKAGE_ROOT}/templates/adr.md" "${rt_templates}/adr.md"
        copy_file "${PACKAGE_ROOT}/templates/prop.md" "${rt_templates}/prop.md"
        if [[ "$(canonicalize_blueprint "$bp")" == "product" ]]; then
          copy_file "${PACKAGE_ROOT}/templates/prd.md" "${rt_templates}/prd.md"
        fi
      done
      ;;
  esac
  return 0
}

components_yaml_bool() {
  [[ "${1:-0}" -eq 1 ]] && echo true || echo false
}

# Emit components: block for state file.
components_state_yaml() {
  cat <<EOF
depth: ${INSTALL_DEPTH:-harness}
components:
  standard: $(components_yaml_bool "${COMP_STANDARD:-0}")
  skill: $(components_yaml_bool "${COMP_SKILL:-0}")
  workflow: $(components_yaml_bool "${COMP_WORKFLOW:-0}")
  memory: $(components_yaml_bool "${COMP_MEMORY:-0}")
  seed: $(components_yaml_bool "${COMP_SEED:-0}")
EOF
}

# Interactive component picker (numbers). Sets COMP_*.
select_components() {
  COMP_STANDARD=0
  COMP_SKILL=0
  COMP_WORKFLOW=0
  COMP_MEMORY=0
  echo "Pick what to install (numbers, e.g. 1,3):" >&2
  echo "  1) rules     — coding constraints" >&2
  echo "  2) skills    — SKILL.md procedures" >&2
  echo "  3) commands  — slash / command playbooks" >&2
  echo "  4) memory    — PLANNING / DECISIONS templates" >&2
  if [[ "${OUT_COMP_STANDARD:-0}" -eq 1 || "${OUT_COMP_SKILL:-0}" -eq 1 || "${OUT_COMP_WORKFLOW:-0}" -eq 1 || "${OUT_COMP_MEMORY:-0}" -eq 1 ]]; then
    local -a have=()
    [[ "${OUT_COMP_STANDARD:-0}" -eq 1 ]] && have+=("rules")
    [[ "${OUT_COMP_SKILL:-0}" -eq 1 ]] && have+=("skills")
    [[ "${OUT_COMP_WORKFLOW:-0}" -eq 1 ]] && have+=("commands")
    [[ "${OUT_COMP_MEMORY:-0}" -eq 1 ]] && have+=("memory")
    echo "Already installed: $(components_join_labels "${have[@]}")" >&2
  fi
  local raw csv
  if declare -F prompt_line >/dev/null 2>&1; then
    prompt_line "components" "1,2" || return 1
    raw="${BP_PROMPT_VALUE}"
  else
    printf 'components [default 1,2]: ' >&2
    read -r raw || return 1
  fi
  if [[ -z "${raw//[[:space:]]/}" ]]; then
    raw="1,2"
  fi
  csv="$(components_normalize_picker_input "$raw")" || return 1
  components_parse_csv "$csv"
}

select_install_depth() {
  INSTALL_DEPTH="harness"
  if [[ ! -t 0 || ! -t 1 ]]; then
    return 0
  fi
  echo "Install depth [1-3] (default 1):" >&2
  printf '  1) Full      — everything %s(recommended)%s\n' \
    "$(term_color green)" "$(term_color reset)" >&2
  echo "  2) Standards — rules + commands only" >&2
  echo "  3) Custom    — pick components" >&2
  local choice
  printf '> ' >&2
  read -r choice || return 1
  case "$choice" in
    1|harness|full|"") INSTALL_DEPTH="harness" ;;
    2|standards) INSTALL_DEPTH="standards" ;;
    3|custom) INSTALL_DEPTH="custom" ;;
    *) echo "unknown depth: $choice (use 1, 2, or 3)" >&2; return 1 ;;
  esac
}
