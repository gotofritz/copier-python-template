# troglodyte — shared config + flag-file helpers (bash port).
# Sourced by troglodyte-activate.sh and troglodyte-mode-tracker.sh. Not executable.

TROGLODYTE_MAX_FLAG_BYTES=64

# What a prompt in plain words has to say. POSIX classes only: BSD grep has no \b.
TROGLODYTE_ON_RE='^(please )?troglodyte mode[.!]?$|(^|[[:space:]])(activate|enable|turn on|start|use|talk like)( a)? troglodyte([^[:alnum:]-]|$)'
# With one of these words it does not switch on.
TROGLODYTE_NOT_RE="(^|[[:space:]])(not|don't|never|how|why|what)([[:space:]]|$)"
TROGLODYTE_OFF_RE='(^|[[:space:]])(stop|disable|deactivate|turn off) troglodyte([^[:alnum:]-]|$)|^troglodyte( mode)? off[.!]?$|^normal mode( please)?[.!]?$'

troglodyte_dir() {
    printf '%s' "${CLAUDE_CONFIG_DIR:-$HOME/.claude}"
}

troglodyte_flag_path() {
    printf '%s/.troglodyte-active' "$(troglodyte_dir)"
}

troglodyte_is_level() {
    case "$1" in
        full | ultra) return 0 ;;
        *) return 1 ;;
    esac
}

# The level of a new session, or off: TROGLODYTE_DEFAULT_MODE, else defaultMode in
# the config file, else full.
troglodyte_default_mode() {
    local config="${XDG_CONFIG_HOME:-$HOME/.config}/troglodyte/config.json" from_file="" name
    if [ -f "$config" ] && command -v jq >/dev/null 2>&1; then
        from_file=$(jq -r '.defaultMode // ""' "$config" 2>/dev/null)
    fi
    for name in "${TROGLODYTE_DEFAULT_MODE:-}" "$from_file"; do
        name=$(printf '%s' "$name" | tr '[:upper:]' '[:lower:]')
        if [ "$name" = "off" ] || troglodyte_is_level "$name"; then
            printf '%s' "$name"
            return 0
        fi
    done
    printf 'full'
}

# The rules of a level: its skill without the frontmatter. $1 is the folder of
# the hooks.
troglodyte_rules() {
    local name=troglodyte skill
    [ "$2" = "ultra" ] && name=troglodyte-ultra
    skill="$1/../skills/$name/SKILL.md"
    if [ -f "$skill" ]; then
        awk 'NR == 1 && $0 == "---" { fm = 1; next } fm && $0 == "---" { fm = 0; next } !fm' "$skill"
    else
        printf 'Answer in few words. Keep every technical fact. Code, commits and documents: write normally.'
    fi
}

# Best-effort symlink-safe write: refuses if flag is a symlink, writes via
# temp + rename with 0600 perms. Silent on any filesystem error.
troglodyte_write_flag() {
    local mode=$1 flag dir tmp
    flag=$(troglodyte_flag_path)
    dir=$(dirname "$flag")
    [ -d "$dir" ] || mkdir -p "$dir" 2>/dev/null || return 0
    if [ -L "$flag" ]; then return 0; fi
    tmp="$dir/.troglodyte-active.$$.$(date +%s 2>/dev/null || printf 0)"
    ( umask 077 && printf '%s' "$mode" > "$tmp" ) 2>/dev/null || { rm -f -- "$tmp" 2>/dev/null; return 0; }
    mv -f -- "$tmp" "$flag" 2>/dev/null || rm -f -- "$tmp" 2>/dev/null
}

troglodyte_clear_flag() {
    rm -f -- "$(troglodyte_flag_path)" 2>/dev/null || true
}

# Symlink-safe, size-capped, whitelist-validated read. Echoes the level on
# success; returns non-zero on any anomaly (no output).
troglodyte_read_flag() {
    local flag mode size
    flag=$(troglodyte_flag_path)
    [ -L "$flag" ] && return 1
    [ -f "$flag" ] || return 1
    size=$(wc -c < "$flag" 2>/dev/null | tr -d ' ')
    [ -z "$size" ] && return 1
    [ "$size" -gt "$TROGLODYTE_MAX_FLAG_BYTES" ] && return 1
    mode=$(head -c "$TROGLODYTE_MAX_FLAG_BYTES" "$flag" 2>/dev/null \
        | tr -d '\n\r' \
        | tr '[:upper:]' '[:lower:]' \
        | tr -cd 'a-z0-9-')
    troglodyte_is_level "$mode" || return 1
    printf '%s' "$mode"
}
