#!/usr/bin/env bash
# troglodyte — Claude Code SessionStart hook.
# Writes the flag file, then gives the rules of the level, which Claude Code adds
# to the context.
#
# A new or cleared session starts at the default level. After a resume or a
# compaction the level stays what it was, off included. `.source` in the hook's
# stdin JSON says which one this is; without it, treat the start as new.

set -u

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=./troglodyte-config.sh
. "$SCRIPT_DIR/troglodyte-config.sh"

source_event=""
if [ ! -t 0 ] && command -v jq >/dev/null 2>&1; then
    source_event=$(jq -r '.source // ""' 2>/dev/null || true)
fi

case "$source_event" in
    resume | compact) mode=$(troglodyte_read_flag 2>/dev/null) || mode=off ;;
    *) mode=$(troglodyte_default_mode) ;;
esac

if [ "$mode" = "off" ]; then
    troglodyte_clear_flag
    exit 0
fi

troglodyte_write_flag "$mode"
printf 'TROGLODYTE MODE ACTIVE — level: %s\n\n%s' "$mode" "$(troglodyte_rules "$SCRIPT_DIR" "$mode")"
