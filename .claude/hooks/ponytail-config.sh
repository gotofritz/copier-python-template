# ponytail — shared config + flag-file helpers (bash port, for bash 3.2+).
# Sourced by ponytail-activate.sh, ponytail-mode-tracker.sh and the tests.
# Not executable. Mirrors troglodyte-config.sh; the behaviour follows upstream's
# hooks/ponytail-config.js (https://github.com/DietrichGebert/ponytail).
#
# Default level, first match wins: $PONYTAIL_DEFAULT_MODE, then `defaultMode`
# in ${XDG_CONFIG_HOME:-~/.config}/ponytail/config.json, then `full`.

PONYTAIL_VALID_MODES="off lite full ultra"
PONYTAIL_MAX_FLAG_BYTES=64

ponytail_dir() {
    printf '%s' "${CLAUDE_CONFIG_DIR:-$HOME/.claude}"
}

ponytail_flag_path() {
    printf '%s/.ponytail-active' "$(ponytail_dir)"
}

ponytail_is_valid_mode() {
    case " $PONYTAIL_VALID_MODES " in
        *" $1 "*) return 0 ;;
    esac
    return 1
}

ponytail_default_mode() {
    local mode
    if [ -n "${PONYTAIL_DEFAULT_MODE:-}" ]; then
        mode=$(printf '%s' "$PONYTAIL_DEFAULT_MODE" | tr '[:upper:]' '[:lower:]' | tr -d '[:space:]')
        if ponytail_is_valid_mode "$mode"; then
            printf '%s' "$mode"
            return 0
        fi
    fi

    local config_path="${XDG_CONFIG_HOME:-$HOME/.config}/ponytail/config.json"
    if [ -f "$config_path" ]; then
        if ! command -v jq >/dev/null 2>&1; then
            printf 'ponytail: jq required to read %s — using default mode\n' "$config_path" >&2
        else
            mode=$(jq -r '.defaultMode // ""' "$config_path" 2>/dev/null | tr '[:upper:]' '[:lower:]' | tr -d '[:space:]')
            if [ -n "$mode" ] && ponytail_is_valid_mode "$mode"; then
                printf '%s' "$mode"
                return 0
            fi
        fi
    fi

    printf 'full'
}

# "stop ponytail" and "normal mode" turn ponytail off, but only as the whole
# message (ignoring case and trailing punctuation). Matching them anywhere
# turned it off mid-task for requests like "add a normal mode toggle".
ponytail_is_deactivation() {
    local t
    t=$(printf '%s' "$1" | tr '[:upper:]' '[:lower:]' \
        | sed -e 's/^[[:space:]]*//' -e 's/[[:space:]]*$//' -e 's/[.!?[:space:]]*$//')
    [ "$t" = "stop ponytail" ] || [ "$t" = "normal mode" ]
}

# Best-effort symlink-safe write: refuses if the flag is a symlink, writes via
# temp + rename with 0600 perms. Silent on any filesystem error.
ponytail_write_flag() {
    local mode=$1 flag dir tmp
    flag=$(ponytail_flag_path)
    dir=$(dirname "$flag")
    [ -d "$dir" ] || mkdir -p "$dir" 2>/dev/null || return 0
    if [ -L "$flag" ]; then return 0; fi
    tmp="$dir/.ponytail-active.$$.$(date +%s 2>/dev/null || printf 0)"
    ( umask 077 && printf '%s' "$mode" > "$tmp" ) 2>/dev/null || { rm -f -- "$tmp" 2>/dev/null; return 0; }
    mv -f -- "$tmp" "$flag" 2>/dev/null || rm -f -- "$tmp" 2>/dev/null
}

ponytail_clear_flag() {
    rm -f -- "$(ponytail_flag_path)" 2>/dev/null || true
}

# Symlink-safe, size-capped, whitelist-validated read. Echoes the mode on
# success; returns non-zero on any anomaly (no output). "off" is never a
# live level: an off flag is the same as no flag.
ponytail_read_flag() {
    local flag mode size
    flag=$(ponytail_flag_path)
    [ -L "$flag" ] && return 1
    [ -f "$flag" ] || return 1
    size=$(wc -c < "$flag" 2>/dev/null | tr -d ' ')
    [ -z "$size" ] && return 1
    [ "$size" -gt "$PONYTAIL_MAX_FLAG_BYTES" ] && return 1
    mode=$(head -c "$PONYTAIL_MAX_FLAG_BYTES" "$flag" 2>/dev/null \
        | tr -d '\n\r' \
        | tr '[:upper:]' '[:lower:]' \
        | tr -cd 'a-z0-9-')
    ponytail_is_valid_mode "$mode" || return 1
    [ "$mode" = "off" ] && return 1
    printf '%s' "$mode"
}

# The skill body without its frontmatter, keeping only the active level's row
# of the intensity table and its worked examples (`- lite: "..."`), so the
# model is not shown rules for the levels it is not in.
# usage: ponytail_skill_body <skill-file> <level>
ponytail_skill_body() {
    awk -v label="$2" '
        BEGIN { in_fm = 0 }
        NR == 1 && $0 == "---" { in_fm = 1; next }
        in_fm && $0 == "---"   { in_fm = 0; next }
        in_fm { next }
        /^\|[[:space:]]*\*\*(lite|full|ultra)\*\*[[:space:]]*\|/ {
            if (index($0, "**" label "**") > 0) print
            next
        }
        /^- (lite|full|ultra): "/ {
            if (substr($0, 3, length(label) + 1) == label ":") print
            next
        }
        { print }
    ' "$1"
}

ponytail_fallback_rules() {
    printf 'PONYTAIL MODE ACTIVE — level: %s\n\nLazy senior dev: the smallest change that fully solves the task. Reuse what the codebase has, then the standard library, then an installed dependency; no abstraction, option or config nobody asked for. Finish every part the task needs, including callers and tests. End with one or two lines: what you skipped or did not check, and any risk. Switch: /ponytail lite|full|ultra. Off: "stop ponytail" or "normal mode".' "$1"
}
