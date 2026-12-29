#!/usr/bin/env bash
# Refuse an edit to a file that frip shares between repositories.
#
# The section "Files shared through frip" of .agents/rules/common.md says how to
# work with them. This looks at the units under `synced` in the .fripouille.yml
# of the repository that holds the file, whatever folder the session is in.
#
# An edit goes through on a branch made for it, [<issue>-]<type>-frip-<slug>,
# and on frip's own frip/… branches. It also goes through when this cannot tell:
# without jq, git or a .fripouille.yml.
#
# It is a guard rail: it does not see a file written through Bash.
#
# It runs on macOS's bash 3.2.
set -o pipefail

FILE=$(jq -r '.tool_input.file_path // empty' 2>/dev/null)
[[ -n "$FILE" ]] || exit 0

# The nearest folder that is there: the edit can make new ones.
DIR=$(dirname "$FILE")
REST=$(basename "$FILE")
while [[ ! -d "$DIR" ]]; do
  REST="$(basename "$DIR")/$REST"
  DIR=$(dirname "$DIR")
done
ROOT=$(git -C "$DIR" rev-parse --show-toplevel 2>/dev/null) || exit 0
[[ -f "$ROOT/.fripouille.yml" ]] || exit 0
REL="$(cd "$DIR" && pwd -P)/$REST" # as git has ROOT, with no links
REL="${REL#"$ROOT"/}"

BRANCH=$(git -C "$ROOT" symbolic-ref --short -q HEAD)
OWN_BRANCH='^([0-9]+-)?[a-z]+-frip-.'
[[ "$BRANCH" == frip/* || "$BRANCH" =~ $OWN_BRANCH ]] && exit 0

# in_skill <name>: is it in the skill, or in the link to it?
in_skill() {
  case "$REL" in
    .agents/skills/$1 | .agents/skills/$1/* | .claude/skills/$1 | .claude/skills/$1/*) return 0 ;;
  esac
  return 1
}

# holds <unit> <its main file>: is the file one of the unit's? A test in
# fripouille compares this with the units frip knows.
holds() {
  local name="${1#*/}"
  [[ "$REL" == "$2" ]] && return 0
  case "$1" in
    make/*) [[ "$REL" == "${2%.mk}" || "$REL" == "${2%.mk}"/* ]] && return 0 ;;
    github/settings)
      case "$REL" in
        infra/modules/repository | infra/modules/repository/* | infra/versions.tf | infra/.terraform.lock.hcl) return 0 ;;
        infra/.gitignore | infra/README.md | .github/workflows/terraform.yml) return 0 ;;
      esac
      ;;
    github/release-go) [[ "$REL" == .github/workflows/release.yml ]] && return 0 ;;
    github/retry) [[ "$REL" == .github/scripts/retry-without-runner.sh ]] && return 0 ;;
    agents/common)
      case "$REL" in
        .claude/hooks/check-branch-name.sh | .claude/hooks/check-shared-files.sh) return 0 ;;
      esac
      ;;
    agents/tdd) [[ "$REL" == .claude/hooks/check-tdd.sh ]] || in_skill tdd && return 0 ;;
    agents/deai) in_skill deai && return 0 ;;
    agents/openspec) in_skill openspec || in_skill 'openspec-*' && return 0 ;;
    agents/troglodyte | agents/ponytail)
      in_skill "$name" || in_skill "$name-*" && return 0
      case "$REL" in
        .claude/hooks/$name-activate.sh | .claude/hooks/$name-config.sh | .claude/hooks/$name-mode-tracker.sh) return 0 ;;
      esac
      ;;
  esac
  return 1
}

deny() {
  local own
  case "$1" in
    make/*) own="A target or setting of this repository's own goes in the Makefile beside the mk folder: settings above the include lines, targets below them." ;;
    github/settings) own="This repository's own settings go in infra/main.tf." ;;
    github/*) own="What only this repository needs goes in another workflow." ;;
    *) own="What only this repository needs goes in its AGENTS.md, which wins over the shared rules, or in a skill or hook with another name." ;;
  esac
  jq -nc --arg file "$REL" --arg unit "$1" --arg own "$own" --arg branch "chore-frip-${1/\//-}" '{
    hookSpecificOutput: {
      hookEventName: "PreToolUse",
      permissionDecision: "deny",
      permissionDecisionReason: ("\($file) is shared between repositories by frip (\($unit)), so it is not changed as part of other work. \($own) If every repository should get the change, propose it to the user. Only once they agree, make it in a pull request of its own, on a branch such as \($branch), where this edit is allowed. See \"Files shared through frip\" in .agents/rules/common.md.")
    }
  }'
  exit 0
}

# Each unit's key comes before its path, on the same line or on one below.
KEY='^[[:space:]]+"?([a-z]+/[A-Za-z0-9_-]+)"?:'
MAIN='path:[[:space:]]*"?([^],}"[:space:]]+)'
synced=false
unit=""
while IFS= read -r line || [[ -n "$line" ]]; do
  case "$line" in
    synced:*) synced=true ;;
    [!\ \#]*) synced=false ;;
  esac
  $synced || continue
  [[ "$line" =~ $KEY ]] && unit="${BASH_REMATCH[1]}"
  if [[ -n "$unit" && "$line" =~ $MAIN ]]; then
    holds "$unit" "${BASH_REMATCH[1]}" && deny "$unit"
    unit=""
  fi
done <"$ROOT/.fripouille.yml"
exit 0
