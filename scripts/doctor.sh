#!/usr/bin/env bash
# Lists what zstack needs and the optional tools it can use.
home="${CLAUDE_HOME:-$HOME/.claude}"
have() { command -v "$1" >/dev/null 2>&1; }
plugin() { compgen -G "$home/plugins/cache/*/$1" >/dev/null || [ -d "$home/plugins/$1" ] || [ -d "$home/skills/$1" ]; }
row() { printf '  %-9s %-22s %s\n' "$1" "$2" "$3"; }
check() { if "${@:3}" >/dev/null 2>&1; then row present "$1" "$2"; else row missing "$1" "$2"; fi; }

echo "zstack requires:"
check git "branches, PRs" have git
check jq "hooks (guards and checkpoint nudges are off without it)" have jq
check python3 "asks before merge or push to main" have python3
check "gh login" "PRs and sync" gh auth status
echo "zstack optional tools (built-in steps cover anything missing):"
check gstack "/office-hours, /ship, /qa-only, /retro..." test -d "$home/skills/gstack"
check ponytail "stricter smallest-change rule" plugin ponytail
check mattpocock-skills "tdd, diagnosing-bugs" plugin mattpocock-skills
check ollama "local-review, local-llm" have ollama
check playwright "z-test UI screenshots" python3 -c "import playwright"
exit 0
