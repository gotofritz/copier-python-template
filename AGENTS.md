# AGENTS.md

Read these first. They apply here, and frip manages them: don't edit them in this
repository.

@.agents/rules/common.md
@.agents/rules/tdd.md
@.agents/rules/openspec.md
@.agents/rules/python.md

## What this is

A [Copier](https://github.com/copier-org/copier) template for Python projects.

```
copier.yml      the questions, and Copier's settings
template/       what a new project gets; *.jinja files are rendered
template/mk     a link to mk/, so a new project starts with the shared make targets
tests/          make a project from the template, and check it
```

Easy to break, and not obvious from any one file:

- **`template/` is not valid Python** until Copier has rendered it, so `ruff`, `ty` and the
  coverage look at `tests/` only.
- **Folder and file names in `template/` hold Jinja too**, such as `{% if cli %}cli{% endif %}`.
- **frip keeps `mk/*.mk` up to date in a project that has them**, not Copier: they are in
  `_skip_if_exists`.
- **The Python rules are about this repository's tests.** A new project has its own Python
  version, from `copier.yml`.

## Only here

- A change to what a project gets needs a test that makes one, in
  `tests/test_project_structure.py`. Update `README.md` when a question or a feature changes.
- frip manages `mk/`, `infra/` except `main.tf` and `imports.tf`, and the workflows
  `audit-python.yml`, `pr-title.yml` and `terraform.yml`: don't edit them here. This
  repository's own make targets go in `Makefile`.
- The repository's settings are in `infra/main.tf` (Terraform): change them there, not on
  GitHub. A PR that touches it gets a plan, and the merge to `main` applies it.
