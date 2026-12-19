# Generic root seed projection for blueprint profiles (e.g. research vault).
# shellcheck shell=bash

# Resolve seed directory for a blueprint dir from `seed:` in blueprint.yaml
# or default `<bp_dir>/seed` when present. Prints path; returns 1 if none.
blueprint_seed_dir() {
  local bp_dir="${1:-}"
  [[ -n "$bp_dir" && -d "$bp_dir" ]] || return 1
  local yaml="${bp_dir}/blueprint.yaml"
  local rel=""
  if [[ -f "$yaml" ]]; then
    rel="$(grep -E '^seed:' "$yaml" 2>/dev/null | head -1 | awk '{print $2}')"
    rel="${rel%\"}"
    rel="${rel#\"}"
    rel="${rel%\'}"
    rel="${rel#\'}"
  fi
  if [[ -n "$rel" && "$rel" != "null" && "$rel" != "~" ]]; then
    if [[ "$rel" = /* ]]; then
      [[ -d "$rel" ]] || return 1
      printf '%s' "$rel"
      return 0
    fi
    if [[ -d "${bp_dir}/${rel}" ]]; then
      printf '%s' "${bp_dir}/${rel}"
      return 0
    fi
    return 1
  fi
  if [[ -d "${bp_dir}/seed" ]]; then
    printf '%s' "${bp_dir}/seed"
    return 0
  fi
  return 1
}

# Project seed tree into dest_root using copy_file (preserve-local / markers).
# Also creates empty directories present in the seed.
# Usage: project_blueprint_seed <dest_root> <bp_dir>
project_blueprint_seed() {
  local dest_root="${1:-}"
  local bp_dir="${2:-}"
  local seed_dir
  if ! seed_dir="$(blueprint_seed_dir "$bp_dir")"; then
    if declare -F emit_warning >/dev/null 2>&1; then
      emit_warning "no seed directory for blueprint at $bp_dir"
    fi
    return 0
  fi
  if declare -F emit_info >/dev/null 2>&1; then
    emit_info "projecting seed → $dest_root (from $seed_dir)"
  fi

  local dir rel
  while IFS= read -r dir; do
    [[ -n "$dir" ]] || continue
    rel="${dir#"$seed_dir"/}"
    [[ -n "$rel" ]] || continue
    if [[ "${DRY_RUN:-0}" -eq 1 ]]; then
      continue
    fi
    mkdir -p "${dest_root}/${rel}"
  done < <(find "$seed_dir" -type d 2>/dev/null | sort)

  local src
  while IFS= read -r src; do
    [[ -n "$src" ]] || continue
    rel="${src#"$seed_dir"/}"
    [[ -n "$rel" ]] || continue
    case "$(basename "$src")" in
      .DS_Store|Thumbs.db) continue ;;
    esac
    # AGENTS.md: do not clobber an existing consumer agent file without marker.
    if [[ "$rel" == "AGENTS.md" || "$rel" == "agents.md" ]]; then
      if [[ -f "${dest_root}/${rel}" ]] && ! grep -qF "$MARKER" "${dest_root}/${rel}" 2>/dev/null; then
        if declare -F emit_file_skipped >/dev/null 2>&1; then
          emit_file_skipped "${dest_root}/${rel}" "preserve agent instructions"
        fi
        continue
      fi
    fi
    if declare -F copy_file >/dev/null 2>&1; then
      copy_file "$src" "${dest_root}/${rel}"
    else
      mkdir -p "$(dirname "${dest_root}/${rel}")"
      cp "$src" "${dest_root}/${rel}"
    fi
  done < <(find "$seed_dir" -type f 2>/dev/null | sort)

  return 0
}

# Whether this install should project seed (harness+research always; custom when COMP_SEED).
should_project_seed() {
  local bp
  bp="$(canonicalize_blueprint "${1:-${BLUEPRINT:-}}")"
  [[ "$bp" == "research" ]] || return 1
  local depth="${INSTALL_DEPTH:-harness}"
  case "$depth" in
    standards) return 1 ;;
    custom)
      [[ "${COMP_SEED:-0}" -eq 1 ]] || return 1
      ;;
    harness|"") ;;
    *) ;;
  esac
  return 0
}

# Profile-exclusive managed runtime extras (relative to a runtime root).
# Used on switch to remove prior profile Blueprint-managed files only.
profile_exclusive_extras() {
  case "${1:-}" in
    product)
      printf '%s\n' "templates/prd.md"
      ;;
    engineering)
      # commit.md is also projected for other profiles via install_runtime — do not exclusive-delete.
      ;;
    research)
      # Vault seed is not removed on switch (Research System SoT).
      ;;
  esac
}

# Remove Blueprint-managed exclusive extras when leaving a profile.
# Never deletes user files without managed marker. Never deletes research vault seed.
# Usage: switch_cleanup_previous_extras <dest_root> <from_profile> <to_profile> <runtimes_csv_or_spaces>
switch_cleanup_previous_extras() {
  local dest_root="${1:-}"
  local from_bp
  from_bp="$(canonicalize_blueprint "${2:-}")"
  local to_bp
  to_bp="$(canonicalize_blueprint "${3:-}")"
  local runtimes="${4:-}"
  [[ -n "$dest_root" && -n "$from_bp" ]] || return 0
  [[ "$from_bp" != "$to_bp" ]] || return 0

  local rel rt rt_root path
  while IFS= read -r rel; do
    [[ -n "$rel" ]] || continue
    for rt in $runtimes; do
      rt_root="$(runtime_root_name "$rt" 2>/dev/null || true)"
      [[ -n "$rt_root" ]] || continue
      path="${dest_root}/${rt_root}/${rel}"
      [[ -f "$path" ]] || continue
      if grep -qF "$MARKER" "$path" 2>/dev/null; then
        if declare -F del_remove_path >/dev/null 2>&1; then
          del_remove_path "$path"
        elif [[ "${DRY_RUN:-0}" -ne 1 ]]; then
          rm -f "$path"
        fi
        if declare -F emit_info >/dev/null 2>&1; then
          emit_info "removed previous profile extra: ${rt_root}/${rel}"
        fi
      fi
    done
  done < <(profile_exclusive_extras "$from_bp")

  # Leaving engineering: drop gitlab overlay commands when overlay cleared.
  if [[ "$from_bp" == "engineering" && "$to_bp" != "engineering" ]]; then
    local name
    for name in prerequisite.md pr.md fix-comment.md sync-dev.md; do
      for rt in $runtimes; do
        rt_root="$(runtime_root_name "$rt" 2>/dev/null || true)"
        [[ -n "$rt_root" ]] || continue
        path="${dest_root}/${rt_root}/commands/${name}"
        [[ -f "$path" ]] || continue
        if grep -qF "$MARKER" "$path" 2>/dev/null; then
          if declare -F del_remove_path >/dev/null 2>&1; then
            del_remove_path "$path"
          elif [[ "${DRY_RUN:-0}" -ne 1 ]]; then
            rm -f "$path"
          fi
          if declare -F emit_info >/dev/null 2>&1; then
            emit_info "removed previous overlay command: ${rt_root}/commands/${name}"
          fi
        fi
      done
    done
  fi
  return 0
}
