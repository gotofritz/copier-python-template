# Contributing

Thank you for helping. This is one person's project, so please make it easy to
see why a change is worth having.

## Start with the problem

Open an issue before you write any code, and say:

- what you were trying to do
- what happened, and what you expected
- how often it gets in your way, and what you do about it now

Leave the solution for later, or offer it as an idea. Wait for an answer: it saves
you from writing something that does not fit. A typo or a broken link needs no
issue.

## The pull request

- Start the description with the problem, in your own words, and link the
  issue. A list of what changed is not enough. A pull request that does not say
  why may be closed.
- Solve one problem, and leave everything else as it is.
- A change in what the project does starts as an
  [OpenSpec](https://github.com/Fission-AI/OpenSpec) proposal. Once the issue has an
  answer, open a draft pull request with the proposal only, in
  `openspec/changes/`, and wait for a yes before you write code. A fix that brings
  back what `openspec/specs/` already says needs no proposal.
- Say how you checked that it works. A change in behaviour comes with a test
  that failed before it.
- Give it a title in the form of [Conventional
  Commits](https://www.conventionalcommits.org), such as `fix: keep the
  order of a list`. A check looks at it.
- Run `make qa` first, where there is one.

The [developer guide](docs/developer-guide.md), where there is one, says how to
set the project up and how it is built.

## Licence

What you send is published under the repository's [licence](LICENSE).
