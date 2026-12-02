---
applyTo: "app/**/*,spec/**/*,db/migrate/**/*,lib/**/*,config/**/*"
---

# Conventions

`docs/CONVENTIONS.md` is the source of truth for this repo's conventions. Each entry carries a `<!-- paths: ... -->` comment naming the files it applies to. Read the convention files whose paths match what you're changing, and follow what they say — not the one-line index summary.

The branch name or PR title carries a ticket ID like `ABC-123`. Whenever the `linear` MCP server is connected, fetch that issue with `linear-get_issue` and read its description and acceptance criteria before writing or reviewing code — every time, not only when something looks off. Flag changes that contradict the ticket and requirements the diff doesn't address. No ID, or no server: work against these conventions alone and don't block on it.
