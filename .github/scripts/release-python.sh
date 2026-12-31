#!/usr/bin/env bash
# Publishes a GitHub release for each Python project of the repository whose version has none yet, with that
# version's section of CHANGELOG.md. `make release` writes both, on a branch.
#
#   release-python.sh <commit>
#
# A project is a folder with a CHANGELOG.md and a pyproject.toml that sets up commitizen, whose tag_format
# gives the tag. A version released under one of its legacy_tag_formats is left alone. Needs gh, Python 3.11 or newer, GITHUB_REPOSITORY, and a token that may write contents.
set -euo pipefail

commit="$1"
notes="$(mktemp)"
trap 'rm -f "$notes"' EXIT

# The tag of a project's version, and on lines of their own the tags it would have had before, or nothing when
# commitizen is not set up.
tags_of() {
  python3 - "$1" <<'PY'
import string, sys, tomllib

with open(sys.argv[1], "rb") as file:
    data = tomllib.load(file)
settings = data.get("tool", {}).get("commitizen")
if settings:
    version = data.get("project", {}).get("version") or settings["version"]
    for form in [settings.get("tag_format", "$version"), *settings.get("legacy_tag_formats", [])]:
        print(string.Template(form).substitute(version=version))
PY
}

failed=0
while IFS= read -r project; do
  folder="$(dirname "$project")"
  changelog="${folder#.}"
  changelog="${changelog:+$changelog/}CHANGELOG.md"
  if [[ -z "$(git ls-files -- "$changelog")" ]]; then
    echo "$project: no CHANGELOG.md yet, make release writes the first one"
    continue
  fi
  tags="$(tags_of "$project")"
  if [[ -z "$tags" ]]; then
    echo "$project does not set up commitizen"
    continue
  fi
  released=""
  while IFS= read -r tag; do
    if gh release view "$tag" --repo "$GITHUB_REPOSITORY" </dev/null >/dev/null 2>&1; then released="$tag"; fi
  done <<<"$tags"
  if [[ -n "$released" ]]; then
    echo "$released is already released"
    continue
  fi
  tag="${tags%%$'\n'*}"
  awk -v tag="$tag" '$1 == "##" && $2 == tag { found = 1; next } found && /^## / { exit } found' "$changelog" >"$notes"
  if [[ ! -s "$notes" ]]; then
    echo "$changelog has no section for $tag" >&2
    failed=1
    continue
  fi
  gh release create "$tag" --repo "$GITHUB_REPOSITORY" --target "$commit" --title "$tag" --notes-file "$notes"
done < <(git ls-files -- pyproject.toml '*/pyproject.toml')
exit "$failed"
