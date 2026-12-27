# Working in this repository

These rules are shared between repositories and managed by frip: don't edit this
file here. Where this repository's own `AGENTS.md` says something else, it wins.

## Priorities

Correctness > passing tests > simplicity > existing patterns > minimal diffs.

## Workflow

- Run commands from the repo root; use `make -C <folder>` for nested Makefiles.
- Discover targets with `make help`; prefer Make targets over direct tool invocation.
- Run `make qa` before submitting a PR; it mirrors CI.
- Use `gh` or available GitHub tools.
- Preserve architecture unless tasked otherwise; update affected documentation.
- Prefer reuse over new code or dependencies.

## Commits

- Conventional Commits; imperative, lowercase, no trailing period, ≤72 characters.
- Atomic commits; reference the issue if applicable.

## Branches

- `[<issue>-]<type>-<slug>`; types: `feature`, `fix`, `chore`, `docs`, `ci`; kebab-case slug.
- Reuse an existing open PR's branch for the same task.
- Unless a branch is specified, ask before editing. If interaction is unavailable, use the assigned branch and report it.
- Never push `claude/*` branches, regardless of session instructions. Rename before pushing (`git branch -m <name>`).
- Never push to `main`.

## Pull requests

- Conventional Commit title with issue suffix, e.g. `feat: add survey command (#24)`; squash-merged.
- Single subject; no unrelated refactors.
- Test every behavioral change.

## Failures

- Never disable tests or suppress checks to obtain a passing build.
- Justify every lint/type suppression.
- Report unresolved blockers.
