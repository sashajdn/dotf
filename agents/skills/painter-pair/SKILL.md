---
name: painter-pair
description: Use from a Codex, Claude, or Antigravity terminal in tmux when the user wants to drive a Neovim code view, inspect a diff, review a PR, or walk through highlighted code in Painter.
---

The terminal harness owns the conversation. Painter is the editor beside it. Resolve the repository before opening: use the current Git worktree if it owns the requested code; in an organisation task, inspect `repos/` and the task's selected repositories. For a loose symbol request, use `rg` on those repositories to find its definition and choose the owning worktree. If more than one definition fits, ask which one. Do not open Neovim at the task workspace root when the code lives in a repository worktree.

Run this skill's `scripts/pair open --root ABSOLUTE_WORKTREE` from the current tmux pane. Codex uses `CODEX_THREAD_ID`; for Claude add `--provider claude --session ID`, and for Antigravity add `--provider antigravity --session ID`. Use the current harness conversation ID, including the one recorded by an organisation task. Neovim opens at the repository root on the left, using 75% of the calling pane’s width. The terminal stays on the right with at least 24 columns. Repeating `open` for the same worktree and session reuses the editor in its current layout. Keep speaking in this conversation. Leave the editor pane open for the engineer.

Read `scripts/pair guide` for the installed plugin's request examples. `scripts/pair call` finds the paired repository from the tmux pane, even when the terminal remains in the task workspace. Pipe one JSON request per action. For a symbol or file request, read its worktree-relative path and range, then `focus` the returned source so the engineer sees the actual file with their normal Neovim configuration and LSP. Inspect state and use returned identities for navigation or proposals. Relay the engineer's shared range or question through `selection`. On a stale result, read the current state and range again.

For a task edit, show the proposal and wait for the engineer to accept or reject it in Neovim. For a PR, navigate its pinned files and hunks. For an explanation, present and revisit its waypoints. Use Painter’s typed interface for all three flows. Leave the pane available until the engineer closes it.
