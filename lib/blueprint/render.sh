# Header, live status, progress, menu, and summary rendering.
# shellcheck shell=bash

BP_HEADER_PROJECT=""
BP_HEADER_ROOT=""
BP_HEADER_BRANCH=""
BP_HEADER_SOURCE=""
BP_HEADER_MODE=""
BP_SPINNER_FRAME=0
BP_SPINNER_CHARS='⠋⠙⠹⠸⠼⠴⠦⠧⠇⠏'

render_status() {
  local kind="$1"
  shift
  local msg="$*"
  local sym color
  case "$kind" in
    running) sym="→"; color="cyan" ;;
    success) sym="✓"; color="green" ;;
    warning) sym="!"; color="yellow" ;;
    error) sym="✗"; color="red" ;;
    skipped) sym="⊘"; color="dim" ;;
    updated) sym="~"; color="cyan" ;;
    added) sym="+"; color="green" ;;
    removed) sym="−"; color="yellow" ;;
    info) sym="·"; color="dim" ;;
    *) sym="·"; color="dim" ;;
  esac
  if [[ "$kind" == "error" ]]; then
    printf '  %s%s%s  %s\n' "$(term_color "$color")" "$sym" "$(term_color reset)" "$msg" >&2
  else
    printf '  %s%s%s  %s\n' "$(term_color "$color")" "$sym" "$(term_color reset)" "$msg"
  fi
}

# Code-style welcome banner: pixel icon | title · meta · path
# Args: version, meta_line, path_line [, status_line under version]
render_banner() {
  local version="$1"
  local meta="$2"
  local path_line="$3"
  local status_line="${4:-}"
  local width
  width="$(term_panel_width)"

  local ver_disp="v${version#v}"
  local meta_disp path_disp status_disp=""
  meta_disp="$(term_truncate "$meta" $((width - 10)))"
  path_disp="$(term_truncate "$path_line" $((width - 10)))"
  if [[ -n "$status_line" ]]; then
    status_disp="$(term_truncate "$status_line" $((width - 10)))"
  fi

  # Compact / CI: no icon. Status (when present) sits on the line under version.
  if [[ "$BP_IS_TTY" -ne 1 || "$BP_IS_CI" -eq 1 || "$width" -lt 48 || "$BP_USE_COLOR" -ne 1 ]]; then
    printf '%sBlueprint%s  %s%s%s\n' \
      "$(term_color bold)" "$(term_color reset)" \
      "$(term_color dim)" "$ver_disp" "$(term_color reset)"
    if [[ -n "$status_disp" ]]; then
      printf '%s%s%s\n' "$(term_color dim)" "$status_disp" "$(term_color reset)"
    fi
    if [[ -n "$meta" ]]; then
      printf '%s%s%s\n' "$(term_color dim)" "$meta_disp" "$(term_color reset)"
    fi
    printf '%s%s%s\n' "$(term_color dim)" "$path_disp" "$(term_color reset)"
    printf '\n'
    return 0
  fi

  # Cyan face (true-color): border + 4-tone fill + dark eyes.
  #   ▛▀▀▀▀▀▀▀▀▀▜
  #   ▌ ●   ●   ▐  bg1
  #   ▌         ▐  bg2
  #   ▌         ▐  bg3
  #   ▌         ▐  bg4
  #   ▙▄▄▄▄▄▄▄▄▄▟
  local c bg1 bg2 bg3 bg4 k r
  c="$(printf '\033[38;2;6;182;212m')"
  bg1="$(printf '\033[48;2;236;254;255m')"
  bg2="$(printf '\033[48;2;207;250;254m')"
  bg3="$(printf '\033[48;2;165;243;252m')"
  bg4="$(printf '\033[48;2;103;232;249m')"
  k="$(printf '\033[38;2;12;74;110m')"
  r="$(printf '\033[0m')"

  printf '%s▄▄▄▄▄▄▄▄▄▄▄%s  %sBlueprint%s  %s%s%s\n' \
    "$c" "$r" "$(term_color bold)" "$r" "$(term_color dim)" "$ver_disp" "$r"
  if [[ -n "$status_disp" ]]; then
    printf '%s%s▌ %s●%s   %s●%s   ▐%s %s%s%s\n' \
      "$c" "$bg1" "$k" "$c$bg1" "$k" "$c$bg1" "$r" \
      "$(term_color dim)" "$status_disp" "$r"
    if [[ -n "$meta" ]]; then
      printf '%s%s▌         ▐%s %s%s%s\n' \
        "$c" "$bg2" "$r" \
        "$(term_color dim)" "$meta_disp" "$r"
      printf '%s%s▌         ▐%s %s%s%s\n' \
        "$c" "$bg3" "$r" \
        "$(term_color dim)" "$path_disp" "$r"
      printf '%s%s▌         ▐%s\n' \
        "$c" "$bg4" "$r"
    else
      printf '%s%s▌         ▐%s %s%s%s\n' \
        "$c" "$bg2" "$r" \
        "$(term_color dim)" "$path_disp" "$r"
      printf '%s%s▌         ▐%s\n' \
        "$c" "$bg3" "$r"
      printf '%s%s▌         ▐%s\n' \
        "$c" "$bg4" "$r"
    fi
  else
    printf '%s%s▌ %s●%s   %s●%s   ▐%s %s%s%s\n' \
      "$c" "$bg1" "$k" "$c$bg1" "$k" "$c$bg1" "$r" \
      "$(term_color dim)" "$meta_disp" "$r"
    printf '%s%s▌         ▐%s %s%s%s\n' \
      "$c" "$bg2" "$r" \
      "$(term_color dim)" "$path_disp" "$r"
    printf '%s%s▌         ▐%s\n' \
      "$c" "$bg3" "$r"
    printf '%s%s▌         ▐%s\n' \
      "$c" "$bg4" "$r"
  fi
  printf '%s▄▄▄▄▄▄▄▄▄▄▄%s\n' "$c" "$r"
  printf '\n'
}

render_header() {
  local project="${BP_HEADER_PROJECT:-unknown}"
  local root="${BP_HEADER_ROOT:-.}"
  local branch="${BP_HEADER_BRANCH:-unknown}"
  local source="${BP_HEADER_SOURCE:-local}"
  local mode="${BP_HEADER_MODE:-Run}"
  local run="${BP_RUN_ID:-}"
  local display_root display_source
  display_root="$(term_home_path "$root")"
  display_source="$(term_redact_url "$source")"

  local ver
  ver="$(package_version 2>/dev/null || echo "0.0.0")"
  local meta
  meta="${mode} · ${branch} · ${display_source}"
  render_banner "$ver" "$meta" "$display_root"

  # Compact run context under the banner (no heavy box).
  if [[ -n "$run" ]]; then
    printf '  %srun%s  %s  %s·%s  %s%s%s\n\n' \
      "$(term_color dim)" "$(term_color reset)" "$run" \
      "$(term_color dim)" "$(term_color reset)" \
      "$(term_color dim)" "$project" "$(term_color reset)"
  fi
}

# Visible width of a string ignoring ANSI CSI sequences.
# Sparkles (✨) is 2 columns in terminal fonts; bash ${#} counts it as 1.
render_visible_len() {
  local s="$1"
  s="$(printf '%s' "$s" | sed -E 's/\x1b\[[0-9;]*[A-Za-z]//g')"
  local n=${#s}
  local rest="$s"
  while [[ "$rest" == *✨* ]]; do
    n=$((n + 1))
    rest="${rest#*✨}"
  done
  printf '%s' "$n"
}

# Pad / truncate plain text to exact visible width (spaces).
render_pad_line() {
  local text="$1"
  local width="$2"
  local len pad
  len="$(render_visible_len "$text")"
  if [[ "$len" -gt "$width" ]]; then
    printf '%s' "${text:0:$width}"
    return 0
  fi
  pad=$((width - len))
  printf '%s%s' "$text" "$(term_repeat ' ' "$pad")"
}

# One version + command pair inside the update panel.
# Args: label current latest command tree_prefix vbar yellow reset inner_width
render_update_announcement_row() {
  local label="$1" cur="$2" lat="$3" cmd="$4" tree="$5" vbar="$6" y="$7" r="$8" inner="$9"
  local label_w=18
  local ver_line cmd_line
  ver_line="$(printf '  %-*s  %s  →  %s' "$label_w" "$label" "$cur" "$lat")"
  cmd_line="$(printf '  %s $ %s' "$tree" "$cmd")"
  printf '  %s%s%s%s%s\n' "$y" "$vbar" "$r" "$(render_pad_line "$ver_line" "$inner")" "$y$vbar$r"
  printf '  %s%s%s%s%s\n' "$y" "$vbar" "$r" "$(render_pad_line "$cmd_line" "$inner")" "$y$vbar$r"
}

# Always-on last-sync line. The yellow panel still appears only when outdated.
render_update_status() {
  if ! command -v updates_status_text >/dev/null 2>&1; then
    return 0
  fi
  local line
  line="$(updates_status_text)"
  [[ -n "$line" ]] || return 0
  printf '  %s%s%s\n\n' "$(term_color dim)" "$line" "$(term_color reset)"
}

# Yellow UPDATE AVAILABLE panel (approved landing mock). No-op when up to date.
render_update_announcement() {
  if ! command -v updates_should_announce >/dev/null 2>&1; then
    return 0
  fi
  if ! updates_should_announce; then
    return 0
  fi

  local use_unicode=0
  local tl tr bl br h v tree
  if [[ "${BP_IS_TTY:-0}" -eq 1 && "${BP_IS_CI:-0}" -eq 0 && "${BP_USE_COLOR:-0}" -eq 1 ]]; then
    use_unicode=1
  fi
  if [[ "$use_unicode" -eq 1 ]]; then
    tl="╭"; tr="╮"; bl="╰"; br="╯"; h="─"; v="│"; tree="└─"
  else
    tl="+"; tr="+"; bl="+"; br="+"; h="-"; v="|"; tree="+-"
  fi

  local width=64
  local term_w="${BP_TERM_WIDTH:-80}"
  if [[ "$term_w" -lt 56 ]]; then width=52; fi

  local inner=$((width - 2))
  local y r
  y="$(term_color yellow)"
  r="$(term_color reset)"

  local title_core=" ✨ UPDATE AVAILABLE "
  if [[ "$use_unicode" -ne 1 ]]; then
    title_core=" UPDATE AVAILABLE "
  fi
  local title_len
  title_len="$(render_visible_len "$title_core")"
  local left=1
  local right=$((inner - left - title_len))
  if [[ "$right" -lt 1 ]]; then
    title_core=" UPDATE AVAILABLE "
    title_len="$(render_visible_len "$title_core")"
    right=$((inner - left - title_len))
  fi
  if [[ "$right" -lt 0 ]]; then right=0; fi

  printf '  %s%s%s%s%s%s%s%s\n' \
    "$y" "$tl" "$(term_repeat "$h" "$left")" \
    "${r}$(term_color bold)${title_core}${r}${y}" \
    "$(term_repeat "$h" "$right")" "$tr" "$r"

  printf '  %s%s%s%s%s\n' "$y" "$v" "$r" "$(render_pad_line "" "$inner")" "$y$v$r"

  local showed=0
  if [[ "${BP_UPDATE_CLI_OUTDATED:-0}" -eq 1 ]]; then
    render_update_announcement_row "blueprint CLI" \
      "${BP_UPDATE_CLI_CURRENT}" "${BP_UPDATE_CLI_LATEST}" \
      "brew upgrade blueprint" "$tree" "$v" "$y" "$r" "$inner"
    showed=1
  fi
  if [[ "${BP_UPDATE_CORE_OUTDATED:-0}" -eq 1 ]]; then
    if [[ "$showed" -eq 1 ]]; then
      printf '  %s%s%s%s%s\n' "$y" "$v" "$r" "$(render_pad_line "" "$inner")" "$y$v$r"
    fi
    render_update_announcement_row "skills core" \
      "${BP_UPDATE_CORE_CURRENT}" "${BP_UPDATE_CORE_LATEST}" \
      "blueprint assets update core" "$tree" "$v" "$y" "$r" "$inner"
    showed=1
  fi

  printf '  %s%s%s%s%s\n' "$y" "$v" "$r" "$(render_pad_line "" "$inner")" "$y$v$r"
  printf '  %s%s%s%s%s\n' \
    "$y" "$bl" "$(term_repeat "$h" "$inner")" "$br" "$r"
  printf '\n'
}

# Full-screen menu chrome (clears first when called via cmd_menu).
# Claude-style framed list: soft outer border, columnar rows, no grid guts.
render_menu() {
  local version="$1"
  local target="$2"
  local display_target
  display_target="$(term_home_path "$target")"

  render_banner "$version" "shared agent blueprints · install · sync" "$display_target"

  local width="${BP_TERM_WIDTH:-80}"
  if [[ "$width" -gt 88 ]]; then width=88; fi
  if [[ "$width" -lt 56 ]]; then width=56; fi

  render_panel_open "Commands" "$width"
  render_panel_cmd_row "1" "install" "Harness + blueprint + runtime + skill-mode" "$width"
  render_panel_cmd_row "2" "sync" "Re-apply installed blueprint" "$width"
  render_panel_cmd_row "3" "update" "Version check + refresh managed context" "$width"
  render_panel_cmd_row "4" "doctor" "Validate package / target health" "$width"
  render_panel_cmd_row "5" "target" "Change consumer project path" "$width"
  render_panel_cmd_row "6" "switch" "Change profile (default / engineering / product / research)" "$width"
  if bp_is_blueprint_package_dir "$target"; then
    render_panel_cmd_row "7" "contrib" "install-contributor (workspace blueprint/ or one package repo)" "$width"
  fi
  render_panel_sep "$width"
  render_panel_cmd_row "h" "help" "Show CLI usage" "$width" "cyan" "left"
  render_panel_cmd_row "q" "quit" "Exit" "$width" "cyan" "left"
  render_panel_cmd_row "del" "" "Remove blueprint from this target" "$width" "yellow" "left"
  render_panel_cmd_row "clean" "" "Delete *.blueprint-backup.* on this target" "$width" "yellow" "left"
  render_panel_cmd_row "Esc" "" "Back to previous screen" "$width" "dim" "left"
  render_panel_close "$width"

  printf '\n'
  printf '  %s›%s ' "$(term_color magenta)$(term_color bold)" "$(term_color reset)"
}

# Soft framed panel helpers (reference-style rounded box).
render_panel_chars() {
  if [[ "${BP_IS_TTY:-0}" -eq 1 && "${BP_IS_CI:-0}" -eq 0 && "${BP_USE_COLOR:-0}" -eq 1 ]]; then
    BP_PANEL_TL="╭"; BP_PANEL_TR="╮"; BP_PANEL_BL="╰"; BP_PANEL_BR="╯"
    BP_PANEL_H="─"; BP_PANEL_V="│"; BP_PANEL_ML="├"; BP_PANEL_MR="┤"
  else
    BP_PANEL_TL="+"; BP_PANEL_TR="+"; BP_PANEL_BL="+"; BP_PANEL_BR="+"
    BP_PANEL_H="-"; BP_PANEL_V="|"; BP_PANEL_ML="+"; BP_PANEL_MR="+"
  fi
}

render_panel_open() {
  local title="$1"
  local width="$2"
  render_panel_chars
  local inner=$((width - 2))
  local title_disp=" ${title} "
  local title_len=${#title_disp}
  local left=1
  local right=$((inner - left - title_len))
  if [[ "$right" -lt 1 ]]; then
    title_disp=" ${title:0:$((inner - 3))} "
    title_len=${#title_disp}
    right=$((inner - left - title_len))
  fi
  if [[ "$right" -lt 0 ]]; then right=0; fi
  printf '  %s%s%s%s%s%s%s%s\n' \
    "$(term_color cyan)" \
    "$BP_PANEL_TL" \
    "$(term_repeat "$BP_PANEL_H" "$left")" \
    "$(term_color bold)${title_disp}$(term_color reset)$(term_color cyan)" \
    "$(term_repeat "$BP_PANEL_H" "$right")" \
    "$BP_PANEL_TR" \
    "$(term_color reset)"
}

render_panel_close() {
  local width="$1"
  render_panel_chars
  local inner=$((width - 2))
  printf '  %s%s%s%s%s\n' \
    "$(term_color cyan)" \
    "$BP_PANEL_BL" \
    "$(term_repeat "$BP_PANEL_H" "$inner")" \
    "$BP_PANEL_BR" \
    "$(term_color reset)"
}

render_panel_sep() {
  local width="$1"
  render_panel_chars
  local inner=$((width - 2))
  printf '  %s%s%s%s%s\n' \
    "$(term_color cyan)" \
    "$BP_PANEL_ML" \
    "$(term_repeat "$BP_PANEL_H" "$inner")" \
    "$BP_PANEL_MR" \
    "$(term_color reset)"
}

# One command row:  key  label  - description
# Optional 5th arg: accent color (default cyan).
# Optional 6th arg: key align left|right (default right).
render_panel_cmd_row() {
  local key="$1"
  local label="$2"
  local desc="$3"
  local width="$4"
  local accent="${5:-cyan}"
  local key_align="${6:-right}"
  render_panel_chars

  local inner=$((width - 2))
  local key_w=3
  if [[ ${#key} -gt "$key_w" ]]; then
    key_w=${#key}
  fi
  if [[ "$key_w" -gt 6 ]]; then
    key_w=6
  fi
  local label_w=8
  local key_s label_s desc_s
  key_s="$(term_pad "$key" "$key_w" "$key_align")"
  label_s="$(term_pad "$label" "$label_w")"

  local prefix_len=$((1 + key_w + 2 + label_w + 3))  # " KK  label    - "
  local desc_max=$((inner - prefix_len - 1))
  if [[ "$desc_max" -lt 8 ]]; then desc_max=8; fi
  desc_s="$(term_truncate "$desc" "$desc_max")"
  local pad=$((inner - prefix_len - ${#desc_s}))
  if [[ "$pad" -lt 0 ]]; then pad=0; fi

  printf '  %s%s%s %s%s%s  %s%s%s %s- %s%s%s%s%s%s\n' \
    "$(term_color cyan)" "$BP_PANEL_V" "$(term_color reset)" \
    "$(term_color "$accent")" "$key_s" "$(term_color reset)" \
    "$(term_color "$accent")" "$label_s" "$(term_color reset)" \
    "$(term_color dim)" \
    "$(term_color reset)" \
    "$desc_s" \
    "$(term_repeat ' ' "$pad")" \
    "$(term_color cyan)${BP_PANEL_V}$(term_color reset)"
}

render_finalize_progress() {
  if [[ "${BP_PROGRESS_ACTIVE:-0}" -eq 1 ]]; then
    term_clear_line
    BP_PROGRESS_ACTIVE=0
    term_show_cursor
  fi
}

render_progress() {
  local current="$1"
  local total="${2:-}"
  local item="${3:-}"

  if [[ "${BP_USE_ANIM:-0}" -ne 1 ]]; then
    return 0
  fi

  if [[ "${BP_PROGRESS_ACTIVE:-0}" -eq 0 ]]; then
    term_hide_cursor
  fi
  BP_PROGRESS_ACTIVE=1

  # Keep term width fresh for long runs / resized panes.
  if [[ -n "${COLUMNS:-}" && "${COLUMNS}" =~ ^[0-9]+$ ]]; then
    BP_TERM_WIDTH="$COLUMNS"
  fi

  local line=""
  if [[ -n "$total" && "$total" =~ ^[0-9]+$ && "$total" -gt 0 ]]; then
    local width=24
    local pct=0
    if [[ "$total" -gt 0 ]]; then
      pct=$((current * 100 / total))
      if [[ "$pct" -gt 100 ]]; then pct=100; fi
    fi
    local filled=$((current * width / total))
    if [[ "$filled" -gt "$width" ]]; then filled=$width; fi
    if [[ "$current" -gt 0 && "$filled" -eq 0 ]]; then filled=1; fi
    local bar="" empty="" i
    for ((i = 0; i < filled; i++)); do bar+="█"; done
    for ((i = filled; i < width; i++)); do empty+="░"; done
    line="$(printf '  %s[%s%s%s]%s %3d%%  %s/%s' \
      "$(term_color cyan)" "$bar" "$(term_color dim)" "$empty" "$(term_color reset)" \
      "$pct" "$current" "$total")"
    if [[ -n "$item" ]]; then
      local plain_len=$(( 4 + width + 2 + 5 + 2 + ${#current} + 1 + ${#total} + 2 ))
      local remain=$((BP_TERM_WIDTH - plain_len))
      if [[ "$remain" -lt 10 ]]; then remain=10; fi
      line="${line}  $(term_truncate "$item" "$remain")"
    fi
  else
    local n=${#BP_SPINNER_CHARS}
    local ch="${BP_SPINNER_CHARS:BP_SPINNER_FRAME:1}"
    BP_SPINNER_FRAME=$(( (BP_SPINNER_FRAME + 1) % n ))
    line="  ${ch} ${BP_PHASE:-Working}  (${current:-0})"
    if [[ -n "$item" ]]; then
      local remain=$((BP_TERM_WIDTH - ${#line} - 4))
      if [[ "$remain" -lt 8 ]]; then remain=8; fi
      line="${line}: $(term_truncate "$item" "$remain")"
    fi
  fi
  term_clear_line
  # Avoid counting ANSI when truncating visual width roughly via printf only.
  printf '%s' "$line"
}

render_divider() {
  local width
  width="$(term_panel_width)"
  printf '\n'
  printf '%s%s%s\n' "$(term_color dim)" "$(term_repeat '─' "$width")" "$(term_color reset)"
}

# Render known consumer targets as a column table.
# Args: package_version path1 ver1 [path2 ver2 ...]
# Writes to stderr (picker UI).
# Columns: # | Name (status icon prefixed, colored) | Profile | Version
# Path is omitted here — shown after pick / in detail views.
render_targets_table() {
  local pkg_ver="${1:-}"
  shift || true
  local pkg_n="${pkg_ver#v}"

  local -a paths=()
  local -a vers=()
  while [[ $# -ge 2 ]]; do
    paths+=("$1")
    vers+=("$2")
    shift 2
  done

  local n=${#paths[@]}
  local width="${BP_TERM_WIDTH:-80}"
  if [[ "$width" -lt 56 ]]; then width=56; fi
  if [[ "$width" -gt 88 ]]; then width=88; fi

  # After # + Profile + Version: remaining width goes to Name.
  local col_num=3
  local col_prof=12
  local col_ver=8
  local overhead=14
  local col_name=$((width - overhead - col_num - col_prof - col_ver))
  if [[ "$col_name" -lt 18 ]]; then col_name=18; fi
  if [[ "$col_name" -gt 36 ]]; then col_name=36; fi

  local fancy=0
  if [[ "${BP_IS_TTY:-0}" -eq 1 && "${BP_IS_CI:-0}" -eq 0 && "${BP_USE_COLOR:-0}" -eq 1 ]]; then
    fancy=1
  fi

  # Match Actions panel: rounded outer corners.
  local tl tr bl br h v tj tj_l tj_r tj_t cross
  if [[ "$fancy" -eq 1 ]]; then
    tl="╭"; tr="╮"; bl="╰"; br="╯"
    h="─"; v="│"
    tj="┬"; tj_l="├"; tj_r="┤"; tj_t="┴"; cross="┼"
  else
    tl="+"; tr="+"; bl="+"; br="+"
    h="-"; v="|"
    tj="+"; tj_l="+"; tj_r="+"; tj_t="+"; cross="+"
  fi

  local seg_num seg_name seg_prof seg_ver
  seg_num="$(term_repeat "$h" $((col_num + 2)))"
  seg_name="$(term_repeat "$h" $((col_name + 2)))"
  seg_prof="$(term_repeat "$h" $((col_prof + 2)))"
  seg_ver="$(term_repeat "$h" $((col_ver + 2)))"

  local rule_top rule_mid rule_bot
  rule_top="${tl}${seg_num}${tj}${seg_name}${tj}${seg_prof}${tj}${seg_ver}${tr}"
  rule_mid="${tj_l}${seg_num}${cross}${seg_name}${cross}${seg_prof}${cross}${seg_ver}${tj_r}"
  rule_bot="${bl}${seg_num}${tj_t}${seg_name}${tj_t}${seg_prof}${tj_t}${seg_ver}${br}"

  printf '  %sKnown projects%s\n\n' "$(term_color bold)" "$(term_color reset)" >&2

  printf '  %s%s%s\n' "$(term_color cyan)" "$rule_top" "$(term_color reset)" >&2

  local c0 c1 c2 c3
  c0="$(term_pad "#" "$col_num" right)"
  c1="$(term_pad "Name" "$col_name")"
  c2="$(term_pad "Profile" "$col_prof")"
  c3="$(term_pad "Version" "$col_ver")"
  printf '  %s%s%s %s %s%s%s %s %s%s%s %s %s%s%s %s %s%s%s\n' \
    "$(term_color cyan)" "$v" "$(term_color reset)" "$c0" \
    "$(term_color cyan)" "$v" "$(term_color reset)" "$c1" \
    "$(term_color cyan)" "$v" "$(term_color reset)" "$c2" \
    "$(term_color cyan)" "$v" "$(term_color reset)" "$c3" \
    "$(term_color cyan)" "$v" "$(term_color reset)" >&2

  printf '  %s%s%s\n' "$(term_color cyan)" "$rule_mid" "$(term_color reset)" >&2

  local i path name tv tv_n profile icon icon_slot icon_color conflict_n backup_n labeled outdated
  for ((i = 0; i < n; i++)); do
    path="${paths[$i]}"
    name="$(basename "$path")"
    tv="${vers[$i]:-?}"
    tv_n="${tv#v}"
    profile="none"
    if command -v targets_profile_for_path >/dev/null 2>&1; then
      profile="$(targets_profile_for_path "$path" 2>/dev/null || true)"
    fi
    if [[ -z "$profile" ]]; then
      profile="none"
    fi
    conflict_n=0
    backup_n=0
    outdated=0
    if command -v target_conflict_count >/dev/null 2>&1; then
      conflict_n="$(target_conflict_count "$path" 2>/dev/null || echo 0)"
    fi
    if command -v target_backup_count >/dev/null 2>&1; then
      backup_n="$(target_backup_count "$path" 2>/dev/null || echo 0)"
    fi
    if [[ ! "$conflict_n" =~ ^[0-9]+$ ]]; then
      conflict_n=0
    fi
    if [[ ! "$backup_n" =~ ^[0-9]+$ ]]; then
      backup_n=0
    fi
    if [[ "$conflict_n" -gt 0 ]]; then
      if [[ "$backup_n" -gt 0 ]]; then
        icon="!*"
      else
        icon="!"
      fi
      icon_color="yellow"
      if [[ -z "$tv_n" || "$tv_n" == "?" || "$tv_n" == "null" ]]; then
        tv_n="?"
      fi
    elif [[ -z "$tv_n" || "$tv_n" == "?" || "$tv_n" == "null" ]]; then
      tv_n="?"
      if [[ "$backup_n" -gt 0 ]]; then
        icon="?*"
        icon_color="yellow"
      else
        icon="?"
        icon_color="dim"
      fi
    elif [[ -n "$pkg_n" && "$tv_n" != "$pkg_n" ]]; then
      outdated=1
      if [[ "$backup_n" -gt 0 ]]; then
        icon="↓*"
        icon_color="yellow"
      else
        icon="↓"
        icon_color="red"
      fi
    else
      if [[ "$backup_n" -gt 0 ]]; then
        icon="✓*"
        icon_color="yellow"
      else
        icon="✓"
        icon_color="green"
      fi
    fi

    # Fixed 2-char icon slot keeps Name/Profile/Version columns aligned.
    if [[ ${#icon} -eq 1 ]]; then
      icon_slot="${icon} "
    else
      icon_slot="$icon"
    fi
    labeled="${icon_slot}${name}"
    c0="$(term_pad "$((i + 1))" "$col_num" right)"
    c1="$(term_pad "$labeled" "$col_name")"
    c2="$(term_pad "$profile" "$col_prof")"
    c3="$(term_pad "v${tv_n}" "$col_ver")"

    printf '  %s%s%s %s%s%s %s%s%s %s%s%s %s%s%s ' \
      "$(term_color cyan)" "$v" "$(term_color reset)" \
      "$(term_color cyan)" "$c0" "$(term_color reset)" \
      "$(term_color cyan)" "$v" "$(term_color reset)" \
      "$(term_color "$icon_color")" "$c1" "$(term_color reset)" \
      "$(term_color cyan)" "$v" "$(term_color reset)" >&2
    if [[ "$profile" == "none" ]]; then
      printf '%s%s%s' "$(term_color dim)" "$c2" "$(term_color reset)" >&2
    else
      printf '%s' "$c2" >&2
    fi
    printf ' %s%s%s ' "$(term_color cyan)" "$v" "$(term_color reset)" >&2
    if [[ "$outdated" -eq 1 ]]; then
      printf '%s%s%s' "$(term_color red)" "$c3" "$(term_color reset)" >&2
    else
      printf '%s' "$c3" >&2
    fi
    printf ' %s%s%s\n' "$(term_color cyan)" "$v" "$(term_color reset)" >&2
  done

  printf '  %s%s%s\n' "$(term_color cyan)" "$rule_bot" "$(term_color reset)" >&2
  printf '  %s%s✓%s current  %s↓%s outdated  %s!%s conflicts  %s*%s needs clean\n' \
    "$(term_color dim)" \
    "$(term_color green)" "$(term_color reset)" \
    "$(term_color red)" "$(term_color reset)" \
    "$(term_color yellow)" "$(term_color reset)" \
    "$(term_color yellow)" "$(term_color reset)" >&2
  printf '\n' >&2
}

# Framed actions panel for target picker (add / cwd / check / rm / clean / q).
# Writes to stderr. cwd uses the process working directory at call time.
render_targets_actions() {
  local width="${1:-56}"
  local cwd_disp
  cwd_disp="$(term_home_path "$(pwd)")"
  if [[ "$width" -gt 64 ]]; then width=64; fi
  if [[ "$width" -lt 48 ]]; then width=48; fi

  render_panel_open "Actions" "$width" >&2
  render_panel_cmd_row "add" "" "Add new target project" "$width" "cyan" "left" >&2
  render_panel_cmd_row "cwd" "" "Use current directory (${cwd_disp})" "$width" "cyan" "left" >&2
  render_panel_cmd_row "check" "" "Force check CLI and core pack versions" "$width" "cyan" "left" >&2
  render_panel_cmd_row "rm" "" "Remove targets (multi: 1,3 or 2-5)" "$width" "yellow" "left" >&2
  render_panel_cmd_row "clean" "" "Delete *.blueprint-backup.* on a target" "$width" "yellow" "left" >&2
  render_panel_cmd_row "q" "" "Quit" "$width" "cyan" "left" >&2
  render_panel_close "$width" >&2
  printf '\n' >&2
}

render_summary_success() {
  local source="${1:-}"
  local duration="${2:-}"
  render_divider
  if [[ "$BP_COUNT_ADDED" -eq 0 && "$BP_COUNT_UPDATED" -eq 0 && "${BP_COUNT_REMOVED:-0}" -eq 0 && "$BP_COUNT_FAILED" -eq 0 && "$BP_COUNT_CONFLICT" -eq 0 ]]; then
    printf '\n  %s✓%s  Blueprint is already up to date.\n' "$(term_color green)" "$(term_color reset)"
    printf '      Checked %s managed files' "$BP_COUNT_CHECKED"
    if [[ -n "$duration" ]]; then
      printf ' in %s' "$duration"
    fi
    printf '.\n'
  else
    if [[ "${BP_OP_NAME:-}" == "del" ]]; then
      printf '\n  %s✓%s  Blueprint removal completed\n' "$(term_color green)" "$(term_color reset)"
    else
      printf '\n  %s✓%s  Blueprint synchronization completed\n' "$(term_color green)" "$(term_color reset)"
    fi
    if [[ -n "$source" ]]; then
      printf '      Source    %s\n' "$(term_redact_url "$source")"
    fi
    if [[ -n "$duration" ]]; then
      printf '      Duration  %s\n' "$duration"
    fi
    printf '\n'
    printf '      %s+%s Added     %s\n' "$(term_color green)" "$(term_color reset)" "$BP_COUNT_ADDED"
    printf '      %s~%s Updated   %s\n' "$(term_color cyan)" "$(term_color reset)" "$BP_COUNT_UPDATED"
    if [[ "${BP_COUNT_REMOVED:-0}" -gt 0 || "${BP_OP_NAME:-}" == "del" ]]; then
      printf '      %s−%s Removed   %s\n' "$(term_color yellow)" "$(term_color reset)" "${BP_COUNT_REMOVED:-0}"
    fi
    printf '      %s⊘%s Skipped   %s\n' "$(term_color dim)" "$(term_color reset)" "$BP_COUNT_SKIPPED"
    if [[ "${BP_COUNT_CONFLICT:-0}" -gt 0 ]]; then
      printf '      %s!%s Conflict  %s\n' "$(term_color yellow)" "$(term_color reset)" "$BP_COUNT_CONFLICT"
    fi
    printf '      %s✗%s Failed    %s\n' "$(term_color red)" "$(term_color reset)" "$BP_COUNT_FAILED"
  fi
  printf '\n      %sRun%s  %s\n\n' "$(term_color dim)" "$(term_color reset)" "$BP_RUN_ID"
}

render_summary_failure() {
  local phase="${BP_PHASE_FAILED:-$BP_PHASE}"
  local reason="${BP_ERROR_REASON:-unknown error}"
  render_divider
  printf '\n  %s✗%s  Blueprint synchronization failed\n' "$(term_color red)" "$(term_color reset)"
  printf '      Phase   %s\n' "${phase:-unknown}"
  printf '      Reason  %s\n' "$reason"
  if [[ "$BP_COUNT_ADDED" -eq 0 && "$BP_COUNT_UPDATED" -eq 0 ]]; then
    printf '      No destination files were modified.\n'
  fi
  printf '\n      %sRun%s  %s\n\n' "$(term_color dim)" "$(term_color reset)" "$BP_RUN_ID"
}
