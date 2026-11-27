---
name: painter-pair
description: Use from a native Codex terminal in tmux when the user wants to inspect a diff together, review a PR in Painter, or walk through highlighted code. Ordinary implementation and text-only questions stay in the current terminal.
---

Run this skill’s `scripts/pair open` from the requested Git worktree in the current Codex pane. It opens or reuses Painter on the right. Keep speaking in this conversation.

Read `scripts/pair guide` for the installed plugin’s request examples. Pipe one JSON request to `scripts/pair call` per action. Inspect state, read live ranges, and use the returned identities for navigation or proposals. Relay the engineer’s shared range or question through the documented selection action. On a stale result, read the current state and range again.

For a task edit, show the proposal and wait for the engineer to accept or reject it in Neovim. For a PR, navigate its pinned files and hunks. For an explanation, present and revisit its waypoints. Use Painter’s typed interface for all three flows. Leave the pane available until the engineer closes it.
