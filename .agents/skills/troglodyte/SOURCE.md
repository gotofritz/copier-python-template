# Source

Adapted from caveman, https://github.com/JuliusBrussee/caveman, version 5.1.0,
at commit `95227c7c981aa64e97c2398cb3d704e2612fe4b7` (2026-12-22). Copyright 2026 Julius Brussee, under the Apache
License 2.0: `LICENSE` and `NOTICE` beside this file, and `LICENSE-MIT` for what
was written before version 3.

This is not caveman, and does not follow its new versions. Changed here:

- `troglodyte` and `troglodyte-ultra` are `caveman` and `ultracave`, renamed,
  shortened and reworded
- `troglodyte-commit` and `troglodyte-review` are `caveman-commit` and
  `caveman-review`, renamed
- `.claude/hooks/troglodyte-*.sh` do in bash a small part of what caveman's Node
  hooks do, so they need only `jq` and run on bash 3.2

Left out: everything that calls a model or starts an agent (`caveman-compress`,
the proxy, the subagents), the statistics, and `megacave`.
