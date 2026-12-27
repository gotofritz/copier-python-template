#!/usr/bin/env bash
# ponytail — Claude Code UserPromptSubmit hook (bash port of upstream's
# ponytail-mode-tracker.js, shaped like troglodyte-mode-tracker.sh).
#
# Reads {prompt, ...} JSON from stdin and:
#   /ponytail [lite|full|ultra|off]   switch level (also @ponytail, $ponytail);
#                                     bare /ponytail turns it on, or reports the
#                                     level when it is already on
#   "stop ponytail" / "normal mode"   off, only as the whole message
#   any other prompt                  one-line reminder while ponytail is on, so
#                                     the mode does not drift in a long session
#
# /ponytail-review, -audit and -debt are one-shot skills, not levels: they are
# not matched here and do not change the flag.

set -u

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=./ponytail-config.sh
. "$SCRIPT_DIR/ponytail-config.sh"

if ! command -v jq >/dev/null 2>&1; then
    printf 'ponytail-mode-tracker: jq is required but not installed — prompt parsing disabled\n' >&2
    exit 0
fi

input=$(cat)
prompt=$(printf '%s' "$input" | jq -r '.prompt // ""' 2>/dev/null || printf '')
prompt=$(printf '%s' "$prompt" | tr '[:upper:]' '[:lower:]' | sed -e 's/^[[:space:]]*//' -e 's/[[:space:]]*$//')

emit() {
    jq -nc --arg ctx "$1" \
        '{hookSpecificOutput: {hookEventName: "UserPromptSubmit", additionalContext: $ctx}}'
}

skill_path="$SCRIPT_DIR/../skills/ponytail/SKILL.md"

# A level was set this turn: confirm it and give the rules for that level only.
announce() {
    local level=$1 header=$2
    if [ -f "$skill_path" ]; then
        emit "$header — level: $level

$(ponytail_skill_body "$skill_path" "$level")"
    else
        emit "$header — level: $level"
    fi
}

# --- "stop ponytail" / "normal mode" ----------------------------------------
if ponytail_is_deactivation "$prompt"; then
    ponytail_clear_flag
    emit "PONYTAIL MODE OFF"
    exit 0
fi

# --- /ponytail [level] ------------------------------------------------------
first=$(printf '%s' "$prompt" | awk '{print $1}')
cmd=$(printf '%s' "$first" | sed -e 's/^[@$]/\//')
case "$cmd" in
    /ponytail | /ponytail:ponytail)
        arg=$(printf '%s' "$prompt" | awk '{print $2}')
        case "$arg" in
            lite | full | ultra)
                ponytail_write_flag "$arg"
                announce "$arg" "PONYTAIL MODE CHANGED"
                ;;
            off)
                ponytail_clear_flag
                emit "PONYTAIL MODE OFF"
                ;;
            "")
                live=$(ponytail_read_flag 2>/dev/null || true)
                if [ -n "$live" ]; then
                    emit "PONYTAIL MODE ACTIVE — level: $live"
                else
                    level=$(ponytail_default_mode)
                    [ "$level" = "off" ] && level=full
                    ponytail_write_flag "$level"
                    announce "$level" "PONYTAIL MODE CHANGED"
                fi
                ;;
            *) ;; # an unknown argument leaves the level alone
        esac
        exit 0
        ;;
esac

# --- per-turn reminder ------------------------------------------------------
active=$(ponytail_read_flag 2>/dev/null || true)
if [ -n "$active" ]; then
    emit "PONYTAIL MODE ACTIVE ($active): the smallest complete change; reuse before writing; the failing test still comes first (the tdd skill wins); end with what you skipped and any risk."
fi
exit 0
