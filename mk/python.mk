# Shared by every Python repository. Managed by frip: change it here and run
# `frip adopt make python`, or keep a repository's own targets in its Makefile.
#
# Settings, given in the Makefile above the include line:
#   PY_PATHS      what lint, typecheck and the fixers look at, src tests unless set
#   COV           the package or folder whose coverage is measured, src unless set
#   COVERAGE_MIN  the lowest coverage test-cov accepts, in percent

.PHONY: setup lint lint-fix fmt typecheck test test-cov coverage-html coverage-badge audit qa

PY_PATHS ?= src tests
COV ?= src
COVERAGE_MIN ?= 85

# Extra pytest arguments, e.g. make test ARGS="tests/test_cli.py -k version"
ARGS ?=

setup: ## Prepare a clone: dependencies from uv.lock, and the git hooks if there are any
	uv sync --locked --all-groups
	@if [ -f .pre-commit-config.yaml ]; then echo "uv run pre-commit install"; uv run pre-commit install; fi

lint: ## Check the code and its formatting with ruff; changes no file
	uv run ruff check $(PY_PATHS)
	uv run ruff format --check $(PY_PATHS)

lint-fix: ## Apply ruff's automatic fixes, then format
	uv run ruff check --fix $(PY_PATHS)
	uv run ruff format $(PY_PATHS)

fmt: ## Format the code
	uv run ruff format $(PY_PATHS)

typecheck: ## Check the types with ty
	uv run ty check $(PY_PATHS)

test: ## Run the tests, without coverage (narrow with ARGS="<path> -k <name>")
	uv run pytest --tb=short $(ARGS)

test-cov: ## Run all tests, fail under COVERAGE_MIN, and write htmlcov/
	uv run pytest --tb=short --cov=$(COV) --cov-report=html:htmlcov --cov-fail-under=$(COVERAGE_MIN) $(ARGS)

coverage-html: ## Open the coverage report of the last make test-cov
	uv run python -m webbrowser "file://$(CURDIR)/htmlcov/index.html"

# CI publishes the file and the README's badge renders it.
coverage-badge: ## Write the last test run's coverage to badge-out/coverage.json (shields.io endpoint)
	@mkdir -p badge-out && pct=$$(uv run coverage report --format=total) || exit 1; \
	if [ "$$pct" -ge 90 ]; then color=brightgreen; \
	elif [ "$$pct" -ge 80 ]; then color=green; \
	elif [ "$$pct" -ge 70 ]; then color=yellowgreen; \
	elif [ "$$pct" -ge 60 ]; then color=yellow; \
	elif [ "$$pct" -ge 50 ]; then color=orange; \
	else color=red; fi; \
	printf '{"schemaVersion": 1, "label": "coverage", "message": "%s%%", "color": "%s"}\n' \
	  "$$pct" "$$color" > badge-out/coverage.json

# Not a pipe from uv: sh would hide its failure and audit an empty list.
audit: ## Check the locked dependencies for known vulnerabilities
	@reqs=$$(uv export --all-groups --no-emit-project --format requirements-txt --quiet) || exit 1; \
	printf '%s\n' "$$reqs" | uvx pip-audit --strict --disable-pip --requirement /dev/stdin

# No recipe here, so a repository can add its own checks: `qa: scenarios`.
qa: lint typecheck test-cov ## Everything that must pass before a PR; changes no file
