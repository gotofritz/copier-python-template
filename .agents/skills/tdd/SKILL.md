---
name: tdd
description: Use before implementing features, bug fixes, behavior changes or refactoring.
---

# TDD

No new behavior without an observed failing test first.
Exceptions require user approval.

## Cycle

1. RED: Write one test for one behavior, exercising production
   code. Fake external boundaries only.
2. VERIFY RED: Run the targeted test. Confirm it fails on the
   expected assertion, not compilation, imports or setup.
   Add minimal compiling stubs if necessary. If it passes,
   fix the test or establish that the behavior already exists.
3. GREEN: Implement only what the failing test requires.
4. VERIFY GREEN: Run the full suite. Fix regressions, not
   assertions, unless the test itself is demonstrably wrong.
5. REFACTOR: Improve structure without changing behavior;
   keep tests green.
6. Repeat for the next behavior.

## Enforcement

- Implementation written before RED: discard your premature
  implementation and restart from the test. Preserve existing
  code and user changes.
- Pure refactoring starts from passing characterization tests;
  add missing coverage before refactoring.
- Before completion, verify every new behavior had an observed
  RED, all tests pass without warnings, and `make qa` passes.
- Discard exploratory implementations before starting TDD.
- Manual verification and compilation do not substitute for RED.
- For bug fixes, RED must reproduce the reported bug.
- Add characterization tests before modifying untested behavior.

## When stuck

- Start with the desired call and assertion.
- Simplify interfaces that make tests unnecessarily complex.
- Inject dependencies when excessive mocking is needed.
- Extract repetitive setup into test helpers.
