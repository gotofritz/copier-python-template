# Shared by every Python repository. Managed by frip: change it only in a pull
# request of its own, then run `frip adopt make python --pr`. A repository's own
# targets go in its Makefile.
#
# Settings, given in the Makefile above the include line:
#   PY_PATHS      what lint, typecheck and the fixers look at, src tests unless set
#   COV           the package or folder whose coverage is measured, src unless set
#   COVERAGE_MIN  the lowest coverage test-cov accepts, in percent
#   RELEASE_PREFIX  what stands before the version in a release's tag, v unless set:
#                 the same as in tag_format of [tool.commitizen]

.PHONY: setup lint lint-fix fmt typecheck test test-cov coverage-html audit release qa

PY_PATHS ?= src tests
COV ?= src
COVERAGE_MIN ?= 85
RELEASE_PREFIX ?= v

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

# Not a pipe from uv: sh would hide its failure and audit an empty list.
audit: ## Check the locked dependencies for known vulnerabilities
	@reqs=$$(uv export --all-groups --no-emit-project --format requirements-txt --quiet) || exit 1; \
	printf '%s\n' "$$reqs" | uvx pip-audit --strict --disable-pip --requirement /dev/stdin

# Run from a clean checkout. Leaves you on the new branch (or on a detached
# origin/main if nothing is releasable) and pushes nothing. When its pull request
# merges, the shared workflow release-python.yml publishes the version.
release: ## Start a release branch: bump the version and CHANGELOG.md from the commits since the last tag
	git diff --quiet HEAD || { echo "Commit or stash your changes first" >&2; exit 1; }
	git fetch origin main --tags
	git switch --detach origin/main
	set -e; next=$$(uv run cz bump --get-next --yes); \
	git switch -c chore-release-$(RELEASE_PREFIX)$$next; \
	uv run cz bump --version-files-only --yes; \
	git add pyproject.toml uv.lock CHANGELOG.md; \
	git commit -m "chore(release): $(RELEASE_PREFIX)$$next"; \
	echo "Push chore-release-$(RELEASE_PREFIX)$$next and open a PR; CI publishes $(RELEASE_PREFIX)$$next when it merges."

# No recipe here, so a repository can add its own checks: `qa: scenarios`.
qa: lint typecheck test-cov ## Everything that must pass before a PR; changes no file
