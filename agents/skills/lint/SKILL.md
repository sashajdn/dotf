---
name: lint
description: Lint code changes only when the user explicitly requests linting.
---

Apply the following patterns to existing code. Maintain the functionality of the written code as best you possibly can.
Any deviation you *must* strictly follow in order to apply the linting rules, present as a code diff for the user *before*
proceeding and acquire approval.

*ONLY* apply this to code changes relative to the base branch. Do not apply to adjacent code that did not change for this work.

Always apply the generic rules below to all changed code in scope. For each language in that code, look beside this file for a matching `<LANGUAGE>.md` guide (for example, `RUST.md` for Rust). If a guide exists, read it and apply its additional rules to changes in that language.

### Generic

- Group related application & test code with newlines. Goal: human readable code at a glance.
- Comments should be written such an agent *or* human reading in 3 months still make sense. Define why rather than what if ambiguous. Define all chestertons fence
- If comments can be inferred by superior code or naming conventions, refactor the code and remove the comment.
- If after the changes made relative to the base branch, functions, structs, methods, consts etc have no callers in application code, remove them and adjacent test calls.
