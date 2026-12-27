#!/usr/bin/env bash
# Refuse a Bash command that makes or pushes a branch named claude/…
#
# A cloud session is told to work on claude/<something>; branches here are
# named [<issue>-]<type>-<slug> (.agents/rules/common.md). The session may keep the local
# branch it starts on, but has to rename it before the first push. This reads
# each git command in the line: checkout -b/-B, switch -c/-C, branch (a new
# name, or the new name of a rename or copy) and push (every destination, or
# the current branch when the push names none). Deleting, listing, checking
# out and fetching such a branch are allowed, so an old one can be cleared up.
#
# It reads the command as words split on spaces, so it can be fooled by an
# unusual shell line; the ruleset on GitHub is what refuses such a branch for
# good.
#
# It runs on macOS's bash 3.2, where an empty array counts as unset: no set -u.
set -o pipefail

COMMAND=$(jq -r '.tool_input.command // empty' 2>/dev/null)
[[ -n "$COMMAND" ]] || exit 0
[[ "$COMMAND" == *git* ]] || exit 0

is_claude() {
  local name="${1#refs/heads/}"
  [[ "$name" == claude/* ]]
}

current_branch() {
  git -C "$1" symbolic-ref --short -q HEAD 2>/dev/null
}

deny() {
  jq -nc --arg name "$1" '{
    hookSpecificOutput: {
      hookEventName: "PreToolUse",
      permissionDecision: "deny",
      permissionDecisionReason: ("Branches named claude/… are not allowed in this repository (\($name)). Name it [<issue>-]<type>-<slug>, as .agents/rules/common.md says, for example fix-export-crash: rename it with git branch -m <new-name>, then push that. This holds even when the session was told to use a claude/ branch.")
    }
  }'
  exit 0
}

# git checkout / git switch: the name after a flag that makes a branch.
check_new_branch() {
  local -a args=("$@")
  local i
  for ((i = 0; i < ${#args[@]}; i++)); do
    case "${args[i]}" in
      -b | -B | -c | -C | --create | --force-create | --orphan)
        is_claude "${args[i + 1]:-}" && deny "${args[i + 1]}"
        ;;
    esac
  done
}

# git branch: the new name, or the new name of a rename or copy.
check_branch() {
  local -a positional=()
  local renaming=false arg skip=false
  for arg in "$@"; do
    if $skip; then
      skip=false
      continue
    fi
    case "$arg" in
      -d | -D | --delete | -l | --list | -r | --remotes | -a | --all | \
        --contains | --no-contains | --merged | --no-merged | --show-current)
        return 0
        ;;
      -m | -M | -c | -C | --move | --copy) renaming=true ;;
      -u | --set-upstream-to) skip=true ;;
      -*) ;;
      *) positional+=("$arg") ;;
    esac
  done
  ((${#positional[@]} > 0)) || return 0
  local name="${positional[0]}"
  $renaming && name="${positional[${#positional[@]} - 1]}"
  is_claude "$name" && deny "$name"
  return 0
}

# git push: every destination; the current branch when none is named.
check_push() {
  local dir="$1"
  shift
  local -a positional=()
  local arg skip=false
  for arg in "$@"; do
    if $skip; then
      skip=false
      continue
    fi
    case "$arg" in
      -d | --delete) return 0 ;;
      -o | --push-option | --repo | --receive-pack | --exec) skip=true ;;
      -*) ;;
      *) positional+=("$arg") ;;
    esac
  done
  local current
  current=$(current_branch "$dir")
  if ((${#positional[@]} < 2)); then
    is_claude "$current" && deny "$current"
    return 0
  fi
  local refspec source destination
  for refspec in "${positional[@]:1}"; do
    refspec="${refspec#+}"
    if [[ "$refspec" == *:* ]]; then
      source="${refspec%%:*}"
      destination="${refspec#*:}"
      [[ -z "$source" ]] && continue # :branch deletes it
    else
      destination="$refspec"
    fi
    [[ "$destination" == HEAD ]] && destination="$current"
    is_claude "$destination" && deny "$destination"
  done
  return 0
}

check_segment() {
  local dir="$1"
  shift
  local -a words=("$@")
  local i=0
  # Variables set for the command, as in GIT_TRACE=1 git push.
  while ((i < ${#words[@]})) && [[ "${words[i]}" == *=* ]]; do
    i=$((i + 1))
  done
  [[ "${words[i]:-}" == git ]] || return 0
  i=$((i + 1))
  # git's own options, before the command.
  while ((i < ${#words[@]})); do
    case "${words[i]}" in
      -C)
        dir="${words[i + 1]:-.}"
        i=$((i + 2))
        ;;
      -c) i=$((i + 2)) ;;
      -*) i=$((i + 1)) ;;
      *) break ;;
    esac
  done
  local command="${words[i]:-}"
  local -a args=("${words[@]:i+1}")
  case "$command" in
    checkout | switch) check_new_branch "${args[@]}" ;;
    branch) check_branch "${args[@]}" ;;
    push) check_push "$dir" "${args[@]}" ;;
  esac
  return 0
}

dir=.
while IFS= read -r segment; do
  read -ra words <<<"$segment"
  ((${#words[@]} > 0)) || continue
  # Quotes around a word, as in 'claude/*'.
  for i in "${!words[@]}"; do
    word="${words[i]#[\"\']}"
    words[i]="${word%[\"\']}"
  done
  if [[ "${words[0]}" == cd ]]; then
    dir="${words[1]:-.}"
    continue
  fi
  check_segment "$dir" "${words[@]}"
done < <(tr ';&|' '\n' <<<"$COMMAND")

exit 0
