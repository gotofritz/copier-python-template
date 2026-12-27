# Python

Shared, and managed by frip: don't edit this file here.

- Use `uv run` or `.venv/bin/`; never system Python.
- `ruff` for formatting/linting, `ty` for type checking, `pytest`.
- Python 3.14 permits `except ValueError, TypeError:`. On SyntaxError, fix the interpreter, not the syntax.
- Type all signatures; use built-in generics and union syntax.
- Use keyword arguments for calls with multiple parameters.
- Absolute imports from the package root.
- Short docstrings, only for public or non-obvious code.
- Justify every lint/type suppression; use sparingly.

### Tests

- `tests/test_<module>.py`, mirroring the source tree.
- Name tests `test_<unit>_<scenario>_<expected>`.
- Follow the repository's existing function/class test style; don't mix.
- Shared fixtures and fakes in `conftest.py`.
- Targeted tests: `make test ARGS="<path or -k expression>"`.
- Full suite with coverage: `make qa`.
