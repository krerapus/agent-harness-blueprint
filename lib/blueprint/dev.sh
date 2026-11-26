# Local developer suite — isolated XDG sandbox under $ROOT/.tmp-dev
# shellcheck shell=bash

dev_root() {
  printf '%s/.tmp-dev' "$ROOT"
}

dev_consumer() {
  printf '%s/consumer' "$(dev_root)"
}

dev_standards() {
  printf '%s/standards' "$(dev_root)"
}

dev_targets_file() {
  printf '%s/targets.json' "$(dev_root)"
}

# Apply sandbox env in the current process (also used by re-exec).
dev_apply_env() {
  export XDG_CONFIG_HOME="$(dev_root)/config"
  export XDG_CACHE_HOME="$(dev_root)/cache"
  export XDG_DATA_HOME="$(dev_root)/data"
  export BLUEPRINT_TARGETS_FILE="$(dev_targets_file)"
  export BLUEPRINT_OFFLINE="${BLUEPRINT_OFFLINE:-1}"
  export ASSETS_OFFLINE="${ASSETS_OFFLINE:-1}"
}

# Re-exec this CLI with sandbox env so XDG is isolated from the caller's home.
dev_bp() {
  local bp="${ROOT}/blueprint"
  if [[ ! -x "$bp" ]]; then
    die "missing executable: $bp"
  fi
  env \
    "XDG_CONFIG_HOME=$(dev_root)/config" \
    "XDG_CACHE_HOME=$(dev_root)/cache" \
    "XDG_DATA_HOME=$(dev_root)/data" \
    "BLUEPRINT_TARGETS_FILE=$(dev_targets_file)" \
    "BLUEPRINT_OFFLINE=${BLUEPRINT_OFFLINE:-1}" \
    "ASSETS_OFFLINE=${ASSETS_OFFLINE:-1}" \
    "CI=${CI:-}" \
    "NO_COLOR=${NO_COLOR:-}" \
    "$bp" "$@"
}

dev_ensure_up() {
  local root
  root="$(dev_root)"
  mkdir -p \
    "${root}/config" \
    "${root}/cache" \
    "${root}/data" \
    "$(dev_consumer)" \
    "$(dev_standards)"
}

cmd_dev_usage() {
  cat <<EOF
Usage: blueprint dev <command> [flags]

Isolated local developer suite (XDG + throwaway consumer under .tmp-dev/).
Uses sibling assets-blueprint when present. Does not touch your real ~/.cache/blueprint.

Commands:
  up          Create .tmp-dev sandbox dirs
  env         Print export lines (eval "\$(blueprint dev env)")
  status      Show sandbox paths + sibling pack resolution
  install     Full install into .tmp-dev/consumer (pass blueprint/runtime flags)
  standards   install-standards into .tmp-dev/standards (commands + rules only)
  sync        sync the sandbox consumer
  doctor      doctor sandbox consumer + assets doctor --offline
  smoke       Run ./tests/cli/smoke.sh
  clean       Delete .tmp-dev (requires --force)
  help        Show this help

Examples:
  ./blueprint dev up
  ./blueprint dev install default --runtime cursor
  ./blueprint dev standards --runtime cursor
  ./blueprint dev sync
  ./blueprint dev smoke
  ./blueprint dev clean --force

Docs: docs/local-development.md
EOF
}

cmd_dev_up() {
  dev_ensure_up
  printf '  %s✓%s  Dev sandbox ready\n' "$(term_color green)" "$(term_color reset)"
  ui_kv "root" "$(dev_root)"
  ui_kv "consumer" "$(dev_consumer)"
  ui_kv "standards" "$(dev_standards)"
  printf '  Next: ./blueprint dev install default --runtime cursor\n'
  printf '        ./blueprint dev standards --runtime cursor\n'
}

cmd_dev_env() {
  # Machine-readable for: eval "$(blueprint dev env)"
  printf 'export XDG_CONFIG_HOME=%q\n' "$(dev_root)/config"
  printf 'export XDG_CACHE_HOME=%q\n' "$(dev_root)/cache"
  printf 'export XDG_DATA_HOME=%q\n' "$(dev_root)/data"
  printf 'export BLUEPRINT_TARGETS_FILE=%q\n' "$(dev_targets_file)"
  printf 'export BLUEPRINT_OFFLINE=1\n'
  printf 'export ASSETS_OFFLINE=1\n'
}

cmd_dev_status() {
  local root consumer sibling="(none)"
  root="$(dev_root)"
  consumer="$(dev_consumer)"
  if assets_repo_root >/dev/null 2>&1; then
    sibling="$(assets_repo_root)"
  fi
  ui_header "Dev suite"
  ui_kv "sandbox" "$root"
  ui_kv "exists" "$([[ -d "$root" ]] && echo yes || echo no)"
  ui_kv "consumer" "$consumer"
  ui_kv "consumer_state" "$([[ -f "${consumer}/.agent-blueprint.yaml" ]] && echo installed || echo absent)"
  ui_kv "standards" "$(dev_standards)"
  ui_kv "standards_state" "$([[ -f "$(dev_standards)/.agent-blueprint.yaml" ]] && echo installed || echo absent)"
  ui_kv "assets_repo" "$sibling"
  ui_kv "offline" "${BLUEPRINT_OFFLINE:-1}"
}

# Forward remaining args + default --runtime when unset; always --target sandbox path.
dev_forward_flags() {
  # Prints flag tokens to stdout (space-separated via printf lines).
  if [[ "${RUNTIME_SET:-0}" -eq 1 && -n "${RUNTIME:-}" ]]; then
    printf -- '--runtime\n%s\n' "$RUNTIME"
  else
    printf -- '--runtime\ncursor\n'
  fi
  if [[ -n "${OVERLAY:-}" ]]; then
    printf -- '--overlay\n%s\n' "$OVERLAY"
  fi
  if [[ "${SKILL_MODE_SET:-0}" -eq 1 && -n "${SKILL_MODE:-}" ]]; then
    printf -- '--skill-mode\n%s\n' "$SKILL_MODE"
  else
    # Avoid interactive skill-mode prompt when re-execing from the suite.
    printf -- '--skill-mode\nrebase\n'
  fi
  if [[ "${DRY_RUN:-0}" -eq 1 ]]; then
    printf -- '--dry-run\n'
  fi
  if [[ "${FORCE:-0}" -eq 1 ]]; then
    printf -- '--force\n'
  fi
  if [[ "${BLUEPRINT_OFFLINE:-0}" -eq 1 || "${ASSETS_OFFLINE:-0}" -eq 1 ]]; then
    printf -- '--offline\n'
  fi
}

cmd_dev_install() {
  dev_ensure_up
  local -a args=(install)
  local a
  for a in "$@"; do
    args+=("$a")
  done
  # If no blueprint positional was passed to `dev install`, use default / global BLUEPRINT.
  local has_bp=0
  for a in "$@"; do
    case "$a" in
      default|engineering|product|startup) has_bp=1 ;;
    esac
  done
  if [[ "$has_bp" -eq 0 ]]; then
    args+=("${BLUEPRINT:-default}")
  fi
  while IFS= read -r line; do
    [[ -n "$line" ]] && args+=("$line")
  done < <(dev_forward_flags)
  args+=(--target "$(dev_consumer)")
  emit_info "dev install → $(dev_consumer)"
  dev_bp "${args[@]}"
}

cmd_dev_standards() {
  dev_ensure_up
  local -a args=(install-standards)
  local a has_bp=0
  for a in "$@"; do
    args+=("$a")
    case "$a" in
      default|engineering|product|startup) has_bp=1 ;;
    esac
  done
  if [[ "$has_bp" -eq 0 ]]; then
    args+=("${BLUEPRINT:-default}")
  fi
  while IFS= read -r line; do
    [[ -n "$line" ]] && args+=("$line")
  done < <(dev_forward_flags)
  args+=(--target "$(dev_standards)")
  emit_info "dev standards → $(dev_standards)"
  dev_bp "${args[@]}"
}

cmd_dev_sync() {
  if [[ ! -f "$(dev_consumer)/.agent-blueprint.yaml" ]]; then
    die "no sandbox install yet — run: blueprint dev install"
  fi
  local -a args=(sync)
  while IFS= read -r line; do
    [[ -n "$line" ]] && args+=("$line")
  done < <(dev_forward_flags)
  args+=(--target "$(dev_consumer)")
  emit_info "dev sync → $(dev_consumer)"
  dev_bp "${args[@]}"
}

cmd_dev_doctor() {
  dev_ensure_up
  local rc=0
  if [[ -f "$(dev_consumer)/.agent-blueprint.yaml" ]]; then
    dev_bp doctor --target "$(dev_consumer)" || rc=$?
  else
    emit_warning "consumer not installed yet — skipping target doctor"
  fi
  dev_bp assets doctor --offline || rc=$?
  return "$rc"
}

cmd_dev_smoke() {
  local smoke="${ROOT}/tests/cli/smoke.sh"
  need_file "$smoke"
  emit_info "running $smoke"
  CI=1 NO_COLOR=1 "$smoke"
}

cmd_dev_clean() {
  local root
  root="$(dev_root)"
  if [[ ! -d "$root" && ! -e "$root" ]]; then
    emit_info "nothing to clean ($root)"
    return 0
  fi
  if [[ "${FORCE:-0}" -ne 1 ]]; then
    die "refusing to delete ${root} — pass --force (e.g. blueprint dev clean --force)"
  fi
  if [[ "$DRY_RUN" -eq 1 ]]; then
    emit_info "dry-run: would remove $root"
    return 0
  fi
  /bin/rm -rf "$root"
  emit_info "removed $root"
}

cmd_dev() {
  local sub="${1:-help}"
  shift || true
  case "$sub" in
    up) cmd_dev_up ;;
    env) cmd_dev_env ;;
    status) cmd_dev_status ;;
    install) cmd_dev_install "$@" ;;
    standards) cmd_dev_standards "$@" ;;
    sync) cmd_dev_sync "$@" ;;
    doctor) cmd_dev_doctor ;;
    smoke) cmd_dev_smoke ;;
    clean) cmd_dev_clean ;;
    -h|--help|help) cmd_dev_usage ;;
    *)
      cmd_dev_usage >&2
      die "unknown blueprint dev command: $sub"
      ;;
  esac
}
