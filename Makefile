# The template's own code is only its tests: template/ is not valid Python until
# copier has rendered it.
PY_PATHS := tests
COV := tests
COVERAGE_MIN := 90

include mk/common.mk
include mk/python.mk

.PHONY: hooks

qa: hooks

hooks: ## Run the pre-commit hooks on every file
	uv run pre-commit run --all-files --hook-stage manual
