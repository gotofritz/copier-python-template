# The template's own code is only its tests: template/ is not valid Python until
# copier has rendered it.
PY_PATHS := tests
COV := tests
COVERAGE_MIN := 90

include mk/common.mk
include mk/python.mk
