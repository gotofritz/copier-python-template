# Test first

Shared, and managed by frip: don't edit this file here.

Every change in behaviour starts with a failing test: red, green, refactor. A bug
fix starts with a test that shows the bug. No exceptions without asking.

Use the `tdd` skill (`.agents/skills/tdd/SKILL.md`) before you write the code.
How to name, place and run a test is in the rule for your language.

1. Write a failing test
2. Run it, and see it fail for the reason you expect
3. Write the least code that makes it pass
4. Refactor with the tests green
5. Run `make qa` before the pull request

`.claude/hooks/check-tdd.sh` stops an agent writing a source file that no test
covers. It is a guard rail, not proof of any of this. `SKIP_TDD_HOOK=1` bypasses
it, only for generated code, configuration or a throwaway prototype, and only
after asking.

A skill that asks for as little code as possible is about how much you write.
This is about the order. Where the two seem to differ, the failing test still
comes first.
