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

## Files shared through frip

frip copies some files into several repositories. `.fripouille.yml` lists them under `synced`, by main file. With `mk/<name>.mk` goes `mk/<name>/`; with a skill, its folder; with `github/settings`, all of `infra/` except `main.tf` and `imports.tf`, and `terraform.yml`. You don't need frip or its repository to work here.

- Never change a shared file, or `synced`, as part of other work.
- Makefile: settings go above the `include` lines, own targets below them, each with a `## ` help text. Before you add a target, look in `make help` and in the settings at the top of `mk/*.mk`.
- `qa: my-check`, without a recipe, adds to a shared target. A recipe would replace the shared one: ask first.
- An improvement that every repository should get: propose it to the user. If they agree, make it in a PR of its own, on a branch such as `chore-frip-make-python`, and name no repository in it. Tell them to run `frip adopt make python --pr` after the merge.
- Something shared is missing, such as a first Makefile: ask the user to run `frip setup make --pr`. Don't copy it from another repository.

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
