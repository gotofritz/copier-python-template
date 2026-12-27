#!/usr/bin/env bash
# troglodyte — Claude Code UserPromptSubmit hook.
#
# Reads {prompt, ...} JSON from stdin and:
#   /troglodyte [full|ultra], /troglodyte-ultra   switch level
#   /troglodyte off|status            off; or say the level, and change nothing
#   "talk like a troglodyte"          on, at the default level
#   "stop troglodyte", "normal mode"  off
#   any other prompt                  a short reminder while it is on, so that it
#                                     does not drift in a long session
#
# A switch gives the rules of the new level: the context still has the old ones.
# /troglodyte-commit and /troglodyte-review are skills, not levels.

set -u

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=./troglodyte-config.sh
. "$SCRIPT_DIR/troglodyte-config.sh"

if ! command -v jq >/dev/null 2>&1; then
    printf 'troglodyte-mode-tracker: jq is required but not installed — prompt parsing disabled\n' >&2
    exit 0
fi

prompt=$(jq -r '.prompt // ""' 2>/dev/null | tr '[:upper:]\n\r\t' '[:lower:]   ' | sed -e 's/  */ /g' -e 's/^ //' -e 's/ $//')

emit() {
    jq -nc --arg ctx "$1" \
        '{hookSpecificOutput: {hookEventName: "UserPromptSubmit", additionalContext: $ctx}}'
}

# Nobody reads the answers of a scheduled task as they come: leave it alone.
case "$prompt" in *"<scheduled-task"*) exit 0 ;; esac

# A command can come as typed, or as <command-name> and <command-args>.
case "$prompt" in
    *"<command-name>"*)
        args=$(printf '%s' "$prompt" | sed -n 's/.*<command-args>\([^<]*\)<.*/\1/p')
        prompt="$(printf '%s' "$prompt" | sed -n 's/.*<command-name> *\([^< ]*\).*/\1/p') $args"
        ;;
esac

active=$(troglodyte_read_flag 2>/dev/null) || active=off
want=$active
cmd=${prompt%% *}
arg=$(printf '%s' "$prompt" | awk '{ print $2 }')
case "$cmd" in
    /troglodyte-ultra) want=ultra ;;
    /troglodyte)
        case "$arg" in
            "") want=on ;;
            full | ultra) want=$arg ;;
            off | stop) want=off ;;
            status)
                emit "Report this status verbatim without changing level: Troglodyte mode: $active"
                exit 0
                ;;
            *)
                emit "Tell the user that this is not a troglodyte level and that nothing changed ($active). Use /troglodyte, /troglodyte ultra or /troglodyte off."
                exit 0
                ;;
        esac
        ;;
    /*) ;; # another command, whatever its arguments say
    *)
        if printf '%s' "$prompt" | grep -qE "$TROGLODYTE_OFF_RE"; then
            want=off
        elif printf '%s' "$prompt" | grep -qE "$TROGLODYTE_ON_RE" &&
            ! printf '%s' "$prompt" | grep -qE "$TROGLODYTE_NOT_RE"; then
            want=on
        fi
        ;;
esac
# Asked for without a level: the default, or full when the default is off.
if [ "$want" = "on" ]; then
    want=$(troglodyte_default_mode)
    [ "$want" = "off" ] && want=full
fi

if [ "$want" = "off" ]; then
    troglodyte_clear_flag
    [ "$active" = "off" ] || emit "TROGLODYTE MODE OFF"
elif [ "$want" != "$active" ]; then
    troglodyte_write_flag "$want"
    emit "TROGLODYTE MODE CHANGED — level: $want

$(troglodyte_rules "$SCRIPT_DIR" "$want")"
else
    emit "TROGLODYTE MODE ACTIVE ($active): keep to its rules. Answer only what was asked. Security warnings, irreversible actions, and anything kept outside the chat: normal prose. Code, commands, paths and errors stay exact."
fi
exit 0
