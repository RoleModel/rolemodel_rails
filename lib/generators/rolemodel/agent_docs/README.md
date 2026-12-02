# Agent Docs Generator

[USAGE](./USAGE)

The agent instructions and conventions a new RoleModel app starts with. `rolemodel:core_setup` runs it.

## What you get

  - `AGENTS.md`, with `CLAUDE.md` pointing at it. Fill in its first sentence: what the app is, and the one fact that changes how every task in it is approached.
  - `docs/CONVENTIONS.md`, an index of the files in `docs/conventions/`. Each entry carries a `<!-- paths: -->` glob naming the files it applies to.
  - `.github/instructions/conventions.instructions.md`, which points Copilot (including code review) at the same conventions.
  - `.claude/hooks/surface_conventions.rb`, registered in `.claude/settings.json`. Before Claude Code edits a file, the hook lists the conventions whose globs match it. It's downloaded from the [`scaffold-docs`](https://github.com/RoleModel/skills/tree/main/skills/scaffold-docs) skill, so there's one copy to maintain, and it needs Ruby on the `PATH`.

The conventions assume the stack `core_setup` installs (Slim, SimpleForm, Optics, Turbo, RSpec with Playwright) and the [`controller-patterns`](https://github.com/RoleModel/skills/tree/main/skills/controller-patterns) skill. For an existing app, use the `scaffold-docs` and `generate-conventions` skills instead.
