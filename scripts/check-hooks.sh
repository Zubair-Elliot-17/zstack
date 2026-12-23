#!/usr/bin/env bash
# CI check: runs the hooks and install.sh against throwaway repos.
set -u
src="$(cd "$(dirname "$0")/.." && pwd)"
t="$(mktemp -d)"; t="$(cd "$t" && pwd -P)"; trap 'rm -rf "$t"' EXIT
export HOME="$t/home" TMPDIR="$t"; mkdir -p "$HOME"
fail=0
bad() { echo "FAIL: $*"; fail=1; }

ask() { jq -n --arg c "$1" '{tool_input:{command:$c}}' | "$src/hooks/git-readonly.sh" auto | grep -q '"ask"'; }
for c in 'gh pr merge 4 --squash' 'git push origin main' 'git push -q origin abc123:main' 'cd x && git push -f origin HEAD:master' 'git commit --no-verify -m x' 'git push origin +main' 'git push origin "main"' $'git push origin main\necho done' 'git commit -n -m x' 'git push --all'; do
  ask "$c" || bad "no ask for: $c"
done
for c in 'git push origin feat/main-menu' 'git push -u origin feat/x' 'git log main' 'npm test' $'git push -u origin feat/x\ngh pr create --base main --fill' 'git commit -m "ask before push to main now"' 'git push origin feat/main'; do
  ask "$c" && bad "asked for: $c"
done

g() { git -C "$t/p" -c user.name=t -c user.email=t@t "$@"; }
git init -q "$t/p"; echo .claude/ > "$t/p/.gitignore"; g add -A; g commit -qm x; g worktree add -q "$t/p-wt" -b wt
bare() { jq -n --arg d "$1" '{cwd:$d,tool_input:{command:"git push"}}' | "$src/hooks/git-readonly.sh" auto | grep -q '"ask"'; }
g branch -M main; bare "$t/p" || bad "no ask for a bare push on main"; bare "$t/p-wt" && bad "asked for a bare push on a branch"
mkdir -p "$t/p/.claude/team"; printf 'Stage: build\n\n## Next action\nship it\n' > "$t/p/.claude/team/STATE.md"
hook() { jq -n --arg e "$1" --arg d "$2" '{hook_event_name:$e,cwd:$d,session_id:"s1"}' | CLAUDE_PROJECT_DIR="${3:-$2}" "$src/hooks/zstack-guard.sh" 2>&1; }
touch -t 202001010000 "$t/p/.claude/team/STATE.md"; echo y > "$t/p-wt/f"
hook Stop "$t/p-wt" >/dev/null; [ $? = 2 ] || bad "guard: stale checkpoint not blocked from a worktree"
hook UserPromptSubmit "$t/p" "$t" | grep -q 'ship it' || bad "guard: no Next action when started elsewhere"
hook UserPromptSubmit "$t/p" "$t" | grep -q 'ship it' && bad "guard: Next action repeated"
printf '\nNext action: old\n' >> "$t/p/.claude/team/STATE.md"
hook UserPromptSubmit "$t/p" | grep -q 'exactly one' || bad "guard: appended Next action not flagged"
CLAUDE_PROJECT_DIR="$t/p-wt" "$src/hooks/team-resume.sh" </dev/null | grep -q 'ship it' || bad "resume: worktree does not find STATE.md"
g add -f .claude/team/STATE.md; g commit -qm s
CLAUDE_PROJECT_DIR="$t/p" "$src/hooks/team-resume.sh" </dev/null | grep -q 'ship it' && bad "resume: loaded a committed STATE.md"

export CLAUDE_HOME="$t/claude home"; mkdir -p "$CLAUDE_HOME/agents"; echo mine > "$CLAUDE_HOME/agents/reviewer.md"
"$src/install.sh" >/dev/null; echo changed > "$CLAUDE_HOME/agents/reviewer.md"; "$src/install.sh" > "$t/out"
[ "$(cat "$CLAUDE_HOME/agents/reviewer.md.bak")" = mine ] || bad "install: backup of the user's file overwritten"
sed -n '/"hooks": {/,/^  }/p' "$t/out" | { echo '{'; cat; echo '}'; } | jq -e . >/dev/null || bad "install: printed hooks are not valid JSON"

[ "$fail" = 0 ] && echo "ok"
exit "$fail"
