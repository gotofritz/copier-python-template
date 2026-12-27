#!/usr/bin/env bash
# Stop an agent writing a source file that no test covers.
#
# The rule depends on the file's extension:
#
#   .go                a *_test.go file in the same folder
#   .py                test_<stem>.py or <stem>_test.py in the tests/ beside
#                      the src/ or the package that holds it. Tests are not
#                      named after modules everywhere, so one that is committed
#                      already is let through
#   .rs                #[cfg(test)] in the file or in what is being written, or
#                      tests/<stem>.rs, <stem>_*.rs or <stem>/ in its crate
#   .swift             a file in Tests/<Module>Tests, for one in Sources/<Module>
#   .ts .tsx .svelte   <stem>.test.* or <stem>.spec.* in the same package, the
#                      nearest folder with a package.json
#
# Any other file is let through, and so are tests, entry points, generated files
# and what the cases below name. This is a guard rail, not a proof that the test
# came first: it cannot see the order things were written in, nor a file written
# through Bash.
#
# SKIP_TDD_HOOK=1 bypasses it, only for generated code, configuration or a
# throwaway prototype, and only after asking.
#
# It runs on macOS's bash 3.2.
set -o pipefail

[[ "$SKIP_TDD_HOOK" == 1 ]] && exit 0

INPUT=$(cat)
FILE=$(jq -r '.tool_input.file_path // empty' <<<"$INPUT" 2>/dev/null)
[[ -n "$FILE" ]] || exit 0

ROOT=$(git rev-parse --show-toplevel 2>/dev/null || pwd)
REL="${FILE#"$ROOT"/}"
DIR=$(dirname "$REL")
BASE=$(basename "$REL")
STEM="${BASE%.*}"

case "/$REL" in
  */.agents/* | */.claude/* | */.git/* | */node_modules/* | */vendor/* | */.venv/*) exit 0 ;;
esac

block() {
  jq -nc --arg rel "$REL" --arg how "$1" \
    '{continue:false,stopReason:"TDD violation: no test covers \($rel). Write \($how) FIRST, watch it fail, then implement."}'
  exit 0
}

# found <folder> <find's test>...: is there such a file below the folder?
found() {
  local dir="$1"
  shift
  [[ -d "$dir" ]] || return 1
  [[ -n "$(find "$dir" \
    -type d \( -name node_modules -o -name .git -o -name .venv -o -name __pycache__ -o -name dist \
    -o -name build -o -name coverage -o -name .output -o -name .wxt -o -name .svelte-kit \) -prune -o \
    -type f \( "$@" \) -print 2>/dev/null | head -n 1)" ]]
}

check_go() {
  [[ "$BASE" == *_test.go || "$REL" == main.go ]] && exit 0
  case "/$DIR/" in
    */cmd/*) exit 0 ;; # thin entry points
  esac
  compgen -G "$ROOT/$DIR/*_test.go" >/dev/null && exit 0
  block "a _test.go file in $DIR"
}

check_python() {
  case "$BASE" in
    __init__.py | __main__.py | conftest.py | test_*.py | *_test.py) exit 0 ;;
    asgi.py | wsgi.py | urls.py | apps.py) exit 0 ;; # Django's wiring
  esac
  case "/$REL" in
    */tests/* | */migrations/*) exit 0 ;;
  esac
  local part # the folder that holds the code and its tests/
  if [[ "/$REL" == */src/* ]]; then
    part="/$REL"
    part="$ROOT${part%%/src/*}"
  elif [[ -f "$ROOT/$DIR/__init__.py" ]]; then
    part="$ROOT/$DIR"
    while [[ -f "$part/__init__.py" && "$part" != "$ROOT" ]]; do
      part=$(dirname "$part")
    done
  else
    exit 0 # a script
  fi
  found "$part/tests" -name "test_$STEM.py" -o -name "${STEM}_test.py" && exit 0
  git cat-file -e "HEAD:$REL" 2>/dev/null && exit 0
  block "tests/.../test_$STEM.py"
}

check_rust() {
  case "$BASE" in
    main.rs | lib.rs | mod.rs | build.rs) exit 0 ;; # wiring
  esac
  [[ "/$REL" == */src/* ]] || exit 0
  case "/$REL" in
    */tests/* | */benches/* | */examples/* | */target/*) exit 0 ;;
  esac
  jq -r '.tool_input | .content // .new_string // empty' <<<"$INPUT" 2>/dev/null | grep -qF '#[cfg(test)]' && exit 0
  grep -qF '#[cfg(test)]' "$ROOT/$REL" 2>/dev/null && exit 0
  local crate="/$REL"
  local tests="$ROOT${crate%%/src/*}/tests"
  [[ -f "$tests/$STEM.rs" || -d "$tests/$STEM" ]] && exit 0
  compgen -G "$tests/${STEM}_*.rs" >/dev/null && exit 0
  block "a #[cfg(test)] module in the file, or tests/$STEM.rs in its crate,"
}

check_swift() {
  local path="/$REL"
  [[ "$path" == */Sources/*/* && "$BASE" != main.swift ]] || exit 0
  local package="${path%%/Sources/*}"
  local module="${path#*/Sources/}"
  module="${module%%/*}"
  found "$ROOT$package/Tests/${module}Tests" -name '*.swift' && exit 0
  block "a test in Tests/${module}Tests"
}

check_typescript() {
  case "$BASE" in
    *.test.* | *.spec.* | *.d.ts) exit 0 ;;
    *.config.ts | *.setup.ts | *.types.ts | types.ts | index.ts) exit 0 ;;
  esac
  case "/$REL" in
    */__tests__/* | */__mocks__/* | */fixtures/* | */tests/* | */test/* | */e2e/*) exit 0 ;;
    # These mount and wire. Behaviour belongs elsewhere, with a test.
    */entrypoints/* | */preview/*) exit 0 ;;
    */dist/* | */build/* | */coverage/* | */.output/* | */.wxt/* | */.svelte-kit/* | */docs/*) exit 0 ;;
  esac
  local package="$DIR"
  while [[ ! -f "$ROOT/$package/package.json" ]]; do
    [[ "$package" == . || "$package" == / ]] && exit 0 # in no package
    package=$(dirname "$package")
  done
  # Card.svelte can have Card.test.ts or Card.svelte.test.ts.
  found "$ROOT/$package" -name "$STEM.test.*" -o -name "$STEM.spec.*" \
    -o -name "$BASE.test.*" -o -name "$BASE.spec.*" && exit 0
  block "$STEM.test.ts beside it, in __tests__/ or in tests/,"
}

case "$BASE" in
  *.go) check_go ;;
  *.py) check_python ;;
  *.rs) check_rust ;;
  *.swift) check_swift ;;
  *.ts | *.tsx | *.svelte) check_typescript ;;
esac
exit 0
