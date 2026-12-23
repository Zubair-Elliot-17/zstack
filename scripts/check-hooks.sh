#!/usr/bin/env bash
# CI check: runs the hooks and install.sh against throwaway repos.
set -u
src="$(cd "$(dirname "$0")/.." && pwd)"
t="$(mktemp -d)"; t="$(cd "$t" && pwd -P)"; trap 'rm -rf "$t"' EXIT
export HOME="$t/home" TMPDIR="$t"; mkdir -p "$HOME"
fail=0
bad() { echo "FAIL: $*"; fail=1; }

ask() { jq -n --arg c "$1" '{tool_input:{command:$c}}' | "$src/hooks/git-readonly.sh" auto | grep -q '"ask"'; }
for c in 'gh pr merge 4 --squash' 'git push origin main' 'git push -q origin abc123:main' 'cd x && git push -f origin HEAD:master' 'git commit --no-verify -m x' 'git push origin +main' 'git push origin "main"' $'git push origin main\necho done' 'git commit -n -m x' 'git push --all' 'git commit -m "x" --no-verify' 'git commit -am "x" -n' 'git commit -nm x' 'git -C /r --no-pager push origin main' 'if true; then git push origin main; fi' 'gh -R o/r pr merge 4' 'gh api -X PUT repos/o/r/pulls/4/merge' $'# don\'t squash\ngit push origin main\necho \'done\'' 'out="$(gh pr merge 4 --squash 2>&1)"' $'git push \\\n  origin main'; do
  ask "$c" || bad "no ask for: $c"
done
for c in 'git push origin feat/main-menu' 'git push -u origin feat/x' 'git log main' 'npm test' $'git push -u origin feat/x\ngh pr create --base main --fill' 'git commit -m "ask before push to main now"' 'git push origin feat/main' 'git commit -m "docs: explain gh pr merge"' 'grep -rn "gh pr merge" skills' $'cat > f <<EOF\ngit push origin main\nEOF' 'git commit --amend --no-edit' 'git commit -m "drop -n and --no-verify"' 'git commit -minit' 'git commit -uno' 'git commit -m -n'; do
  ask "$c" && bad "asked for: $c"
done

g() { git -C "$t/p" -c user.name=t -c user.email=t@t "$@"; }
git init -q "$t/p"; echo .claude/ > "$t/p/.gitignore"; g add -A; g commit -qm x; g worktree add -q "$t/p-wt" -b wt
bare() { jq -n --arg d "$1" '{cwd:$d,tool_input:{command:"git push"}}' | "$src/hooks/git-readonly.sh" auto | grep -q '"ask"'; }
g branch -M main; bare "$t/p" || bad "no ask for a bare push on main"; bare "$t/p-wt" && bad "asked for a bare push on a branch"
run() { jq -n --arg d "$1" --arg c "$2" '{cwd:$d,tool_input:{command:$c}}' | "$src/hooks/git-readonly.sh" auto | grep -q '"ask"'; }
for c in 'git push 2>&1 | tail -3' 'git push origin HEAD 2>&1' $'git push\ngit status' 'git switch main && git push' $'git switch main\ngit push' 'git switch -c feat/q && git switch main && git merge feat/q && git push' 'git checkout . && git push' 'git checkout -- a.ts && git push' 'git push -u origin "$(git branch --show-current)"' 'git push origin "$BRANCH"' 'cd "$REPO" && git push' 'git -C "$REPO" push' 'npm test && { git push origin main; }' 'timeout 60 git push origin main' 'bash -lc "git push origin main"'; do run "$t/p" "$c" || bad "no ask on main for: $c"; done
run "$t" "cd $t/p && git push" || bad "no ask for cd into main"; run "$t" "git -C $t/p push" || bad "no ask for -C main"
run "$t/p" $'cd .\ngit push' || bad "no ask after cd on its own line"
run "$t/p" 'git switch main && git pull && git switch -c fix/x && git push -u origin HEAD' && bad "asked after switching away from main"
run "$t/p" 'git push origin --tags' && bad "asked for a tags-only push"
run "$t/p" 'git -C "$WT" switch -c feat/x && git push' || bad "no ask: a switch elsewhere hid a push from main"
( export PROJ="$t/p"; run "$t/p-wt" 'cd "$PROJ" && git push' ) || bad "no ask for cd into main through a variable"
mkdir -p "$t/p/web"; : > "$t/p/Makefile"
run "$t/p" 'git switch -c feat/y && cd web && git push -u origin HEAD' && bad "branch switch lost after cd into a subfolder"
run "$t/p-wt" 'git switch main && cd . && git push' || bad "no ask: switch to main lost after cd"
g branch release/1.2
for c in 'git checkout Makefile && git push' 'git checkout web && git push' 'git checkout deleted.py && git push' 'git checkout *.lock && git push'; do run "$t/p" "$c" || bad "no ask: file checkout read as a switch: $c"; done
run "$t/p" 'git checkout release/1.2 && git push' && bad "asked after leaving main for a dotted branch"
rm -r "$t/p/web" "$t/p/Makefile"
run "$t/p" "cd $t/p-wt && git push" && bad "asked for cd into a branch"; run "$t/p" 'git switch -c feat/z && git push -u origin HEAD' && bad "asked after switching to a branch"
mkdir -p "$t/p/.claude/team"; printf 'Stage: build\n\n## Next action\nship it\n' > "$t/p/.claude/team/STATE.md"
hook() { jq -n --arg e "$1" --arg d "$2" '{hook_event_name:$e,cwd:$d,session_id:"s1"}' | CLAUDE_PROJECT_DIR="${3:-$2}" "$src/hooks/zstack-guard.sh" 2>&1; }
touch -t 202001010000 "$t/p/.claude/team/STATE.md"; echo y > "$t/p-wt/f"
hook Stop "$t/p-wt" >/dev/null; [ $? = 2 ] || bad "guard: stale checkpoint not blocked from a worktree"
hook UserPromptSubmit "$t/p" "$t" | grep -q 'ship it' || bad "guard: no Next action when started elsewhere"
hook UserPromptSubmit "$t/p" "$t" | grep -q 'ship it' && bad "guard: Next action repeated"
printf '\nNext action: old\n' >> "$t/p/.claude/team/STATE.md"
hook UserPromptSubmit "$t/p" | grep -q 'exactly one' || bad "guard: appended Next action not flagged"
CLAUDE_PROJECT_DIR="$t/p-wt" "$src/hooks/team-resume.sh" </dev/null | grep -q 'ship it' || bad "resume: worktree does not find STATE.md"
printf '.venv-x/\n' >> "$t/p/.gitignore"; rm "$t/p-wt/f"; touch -t 202001010000 "$t/p/.claude/team/STATE.md"
touch -t 201901010000 "$t/p/.gitignore"; mkdir "$t/p/.venv-x"; echo z > "$t/p/.venv-x/o"
hook Stop "$t/p" >/dev/null || bad "guard: blocked on an ignored file"
echo z > "$t/p/new"; hook Stop "$t/p" >/dev/null && bad "guard: untracked work not blocked"
printf -- '- PR open. Next action: wait\n' >> "$t/p/.claude/team/STATE.md"
hook UserPromptSubmit "$t/p" | grep -q 'exactly one' || bad "guard: mid-line Next action not flagged"
mkdir "$t/p/.claude/team/logs"; { echo '## old'; for i in $(seq 40); do echo "line $i of the entry"; done; } > "$t/p/.claude/team/logs/lead.md"
CLAUDE_PROJECT_DIR="$t/p" "$src/hooks/team-resume.sh" </dev/null | grep -q 'line 40 of' || bad "resume: newest log line missing"
g add -f .claude/team/logs/lead.md; g commit -qm l
CLAUDE_PROJECT_DIR="$t/p" "$src/hooks/team-resume.sh" </dev/null | grep -q 'line 40 of' && bad "resume: loaded committed logs"
g rm -q --cached .claude/team/logs/lead.md; g commit -qm u
g add -f .claude/team/STATE.md; g commit -qm s
CLAUDE_PROJECT_DIR="$t/p" "$src/hooks/team-resume.sh" </dev/null | grep -q 'ship it' && bad "resume: loaded a committed STATE.md"

export CLAUDE_HOME="$t/claude home"; mkdir -p "$CLAUDE_HOME/agents"; echo mine > "$CLAUDE_HOME/agents/reviewer.md"
"$src/install.sh" >/dev/null; echo changed > "$CLAUDE_HOME/agents/reviewer.md"; "$src/install.sh" > "$t/out"
[ "$(cat "$CLAUDE_HOME/agents/reviewer.md.bak")" = mine ] || bad "install: backup of the user's file overwritten"
sed -n '/"hooks": {/,/^  }/p' "$t/out" | { echo '{'; cat; echo '}'; } | jq -e . >/dev/null || bad "install: printed hooks are not valid JSON"

[ "$fail" = 0 ] && echo "ok"
exit "$fail"
