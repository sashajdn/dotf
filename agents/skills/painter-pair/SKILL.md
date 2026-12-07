---
name: painter-pair
description: Use from a Codex, Claude, or Antigravity terminal in tmux when the user wants to drive a Neovim code view, inspect a diff, review a PR, or walk through highlighted code in Painter.
---

The terminal harness owns the conversation. Painter is the editor beside it. Resolve the repository before opening: use the current Git worktree if it owns the requested code; in an organisation task, inspect `repos/` and the task's selected repositories. For a loose symbol request, use `rg` on those repositories to find its definition and choose the owning worktree. If more than one definition fits, ask which one. Do not open Neovim at the task workspace root when the code lives in a repository worktree.

Run this skill's `scripts/pair open --root ABSOLUTE_WORKTREE` from the current tmux pane. Codex uses `CODEX_THREAD_ID`; for Claude add `--provider claude --session ID`, and for Antigravity add `--provider antigravity --session ID`. Use the current harness conversation ID, including the one recorded by an organisation task. The command opens or reuses Neovim on the right, at 75% of the available width, with its working directory set to the repository root. Keep speaking in this conversation. Leave the editor pane open for the engineer.

Read `scripts/pair guide` for the installed plugin's request examples. `scripts/pair call` finds the paired repository from the tmux pane, even when the terminal remains in the task workspace. Pipe one JSON request per action. For a symbol or file request, read its worktree-relative path and range, then `focus` the returned source so the engineer sees the actual file with their normal Neovim configuration and LSP. Inspect state and use returned identities for navigation or proposals. Relay the engineer's shared range or question through `selection`. On a stale result, read the current state and range again.

Open a comparison with `review_open` using a GitHub PR URL, local branch, or remote branch and optional base. A copied PR Changes link with a `#r` comment anchor focuses that comment. Use a full ref when a name is ambiguous. Branch review works offline. Use `review_attach` to find a matching PR or supply its explicit URL. Read `state` for the files, pins and current `view`. Pass that view to switch targets, select a file with `review_select`, or traverse hunks with `review_next` and `review_prev`.

Use `review_discussion` to read the saved discussion, including pending review comments, and `review_sync` after GitHub activity. Moved tips leave the pinned comparison visible until an explicit `review_refresh`. To share code, select lines in either pane and run `:PainterShare [question]`. Read `selection` for its side, view and live range. Use `review_note` to save a local note. Use `review_comment` to request inline publication on the verified PR. The engineer confirms it in the editor. Request schemas and examples are in `scripts/pair guide`.

For a task edit, show the proposal and wait for the engineer to accept or reject it in Neovim. For an explanation, present and revisit its waypoints. Leave the pane available until the engineer closes it.
