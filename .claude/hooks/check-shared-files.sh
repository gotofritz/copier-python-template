#!/usr/bin/env bash
# Remind the agent, at an edit to a file that frip shares between repositories.
#
# The section "Files shared through frip" of .agents/rules/common.md says how to
# work with them. This looks at the units under `synced` in the .fripouille.yml
# of the repository that holds the file, whatever folder the session is in.
#
# The edit goes through, on any branch. This says nothing when it cannot tell:
# without jq, git or a .fripouille.yml. It does not see a file written through
# Bash.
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
    github/release-extension) [[ "$REL" == .github/scripts/release-extension.sh ]] && return 0 ;;
    github/release-python) [[ "$REL" == .github/scripts/release-python.sh ]] && return 0 ;;
    github/release-swift) [[ "$REL" == .github/scripts/release-swift || "$REL" == .github/scripts/release-swift/* ]] && return 0 ;;
    github/release-go) [[ "$REL" == .github/workflows/release.yml ]] && return 0 ;;
    tooling/swiftlint) [[ "$REL" == "${2%swiftlint.shared.yml}Tests/.swiftlint.yml" ]] && return 0 ;;
    tooling/browser-extension)
      local folder="${2%eslint.extension.js}"
      [[ "$REL" == "$folder"* ]] || return 1
      case "${REL#"$folder"}" in
        vitest.extension.js | vitest.extension.d.ts | svelte.config.js | .prettierrc.json) return 0 ;;
        tests/setup/fake-browser.setup.ts | tests/setup/testing-library.setup.ts) return 0 ;;
      esac
      ;;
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

remind() {
  local own
  local what="$REL is shared between repositories by frip ($1)."
  local change="Change the shared file only if"
  case "$1" in
    tooling/gitignore | tooling/pre-commit)
      what="Some lines of $REL are shared between repositories by frip ($1): those between \"# frip:begin $1\" and \"# frip:end $1\"."
      own="The other lines are this repository's own, to change freely."
      change="Change a line between the markers, or a marker, only if"
      ;;
    tooling/dependabot)
      what="Some lines of $REL are written by frip for this repository ($1): those between \"# frip:begin $1\" and \"# frip:end $1\"."
      own="The other lines are this repository's own. An entry there wins over the one in the block for the same ecosystem and directory: put other settings in it, and frip update takes frip's out."
      change="Change a line between the markers, which frip update would write again, or a marker, only if"
      ;;
    make/*) own="A target or setting of this repository's own goes in the Makefile beside the mk folder: settings above the include lines, targets below them." ;;
    github/settings) own="This repository's own settings go in infra/main.tf." ;;
    tooling/ruff) own="This repository's own ruff settings go in the .ruff.toml or ruff.toml beside it, which extends it." ;;
    tooling/swiftlint) own="This repository's own SwiftLint settings go in the .swiftlint.yml beside it, which has it as its parent." ;;
    tooling/typescript) own="This repository's own compiler options go in the tsconfig.json beside it, which extends it." ;;
    tooling/eslint) own="This repository's own ESLint rules go in the eslint.config.js beside it, which imports it." ;;
    tooling/browser-extension) own="This repository's own rules go in its eslint.config.js, and its own test settings in its vitest.config.ts: they import the shared ones." ;;
    tooling/swift-format) own="The file is the same in every Swift repository. An exception goes in the code, as // swift-format-ignore with a reason." ;;
    tooling/*) own="An exception goes in the code, such as //nolint with a reason in Go." ;;
    docs/contributing) own="The text is the same in every repository. How to set this one up and work on it goes in docs/developer-guide.md." ;;
    docs/license) own="Changing it changes the terms that others get the code under." ;;
    github/ci-*) own="What only this repository needs to be checked goes in a target that make qa depends on, and a program the checks need in .github/scripts/ci-setup.sh." ;;
    github/pr-template) own="The template is the same in every repository." ;;
    github/*) own="What only this repository needs goes in another workflow." ;;
    *) own="What only this repository needs goes in its AGENTS.md, which wins over the shared rules, or in a skill or hook with another name." ;;
  esac
  jq -nc --arg what "$what" --arg own "$own" --arg change "$change" '{
    hookSpecificOutput: {
      hookEventName: "PreToolUse",
      additionalContext: ("\($what) \($own) \($change) the user agreed to a change for every repository. If they did not, undo this edit. See \"Files shared through frip\" in .agents/rules/common.md.")
    }
  }'
  exit 0
}

# This block has no version, so it is not under `synced`.
[[ "$REL" == .github/dependabot.yml ]] && grep -q '# frip:begin tooling/dependabot' "$FILE" 2>/dev/null && remind tooling/dependabot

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
    holds "$unit" "${BASH_REMATCH[1]}" && remind "$unit"
    unit=""
  fi
done <"$ROOT/.fripouille.yml"
exit 0
