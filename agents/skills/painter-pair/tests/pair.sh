#!/usr/bin/env bash
set -euo pipefail
skill_dir="$(cd "$(dirname "$0")/.." && pwd)"
dotf_dir="$(cd "$skill_dir/../../.." && pwd)"
scratch="$(mktemp -d "${TMPDIR:-/tmp}/painter-skill.XXXXXX")"
trap 'rm -rf "$scratch"' EXIT
# The sync fixture uses only disposable runtime adapters.
env DOTF="$dotf_dir" CODEX_HOME="$scratch/codex" CLAUDE_HOME="$scratch/claude" \
    AGENTS_HOME="$scratch/agents" ESKILLS="$scratch/external skills" EAGENTS="$scratch/external agents" \
    "$dotf_dir/bin/local/bin/agent-skills-sync"
installed="$scratch/codex/skills/painter-pair"
test -L "$installed"
grep -qx 'name: painter-pair' "$installed/SKILL.md"

export XDG_DATA_HOME="$scratch/data with spaces"
unset PAINTER_PLUGIN_DIR
plugin="$XDG_DATA_HOME/nvim/lazy/painter.nvim"
if "$installed/scripts/pair" open 2>"$scratch/error"; then exit 1; fi
grep -q PAINTER_PLUGIN_DIR "$scratch/error"
mkdir -p "$plugin/bin" "$plugin/docs"
cat > "$plugin/bin/painter-pair" <<'HELPER'
#!/usr/bin/env bash
set -euo pipefail
[[ $# == 1 && $1 == call ]]
cat
HELPER
chmod +x "$plugin/bin/painter-pair"
echo 'pair protocol' > "$plugin/docs/native.md"
test "$("$installed/scripts/pair" guide)" = 'pair protocol'
test "$(echo '{"action":"state"}' | "$installed/scripts/pair" call)" = '{"action":"state"}'
export PAINTER_PLUGIN_DIR="$scratch/alternate plugin"
mv "$plugin" "$PAINTER_PLUGIN_DIR"
test "$("$installed/scripts/pair" guide)" = 'pair protocol'
echo 'PASS skill discovery, missing plugin, default and explicit plugin paths, JSON stdin'
