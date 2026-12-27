#!/usr/bin/env bash
# ponytail — Claude Code SessionStart hook (bash port of upstream's
# ponytail-activate.js, shaped like troglodyte-activate.sh).
#
# Writes the flag file, then emits the active level's ruleset to stdout so it
# is injected as hidden SessionStart context.
#
# The level on a fresh session (startup, clear) is the configured default.
# After a resume or a compaction the level you switched to is kept, so the
# rules come back without resetting it. `.source` in the hook's stdin JSON says
# which one this is; without it, treat the start as fresh.

set -u

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=./ponytail-config.sh
. "$SCRIPT_DIR/ponytail-config.sh"

source_event=""
if [ ! -t 0 ] && command -v jq >/dev/null 2>&1; then
    source_event=$(jq -r '.source // ""' 2>/dev/null || true)
fi

mode=""
case "$source_event" in
    resume | compact) mode=$(ponytail_read_flag 2>/dev/null || true) ;;
esac
[ -z "$mode" ] && mode=$(ponytail_default_mode)

if [ "$mode" = "off" ]; then
    ponytail_clear_flag
    exit 0
fi

ponytail_write_flag "$mode"

skill_path="$SCRIPT_DIR/../skills/ponytail/SKILL.md"
if [ -f "$skill_path" ]; then
    printf 'PONYTAIL MODE ACTIVE — level: %s\n\n%s' "$mode" "$(ponytail_skill_body "$skill_path" "$mode")"
else
    ponytail_fallback_rules "$mode"
fi
exit 0
