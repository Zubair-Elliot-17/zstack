#!/bin/bash
# Projects under $ZSTACK_PROJECTS (default ~/claude-work/projects): nudge into zstack and enforce a checkpoint every 30 min.
# UserPromptSubmit prints context; Stop blocks once if the checkpoint is stale.
input=$(cat)
event=$(jq -r '.hook_event_name // empty' <<<"$input")
cwd=$(jq -r '.cwd // empty' <<<"$input")
root="${ZSTACK_PROJECTS:-$HOME/claude-work/projects}"; root="${root/#\~/$HOME}"; root="${root%/}"
[ -d "$cwd" ] || exit 0
# The project is the git checkout (any folder), else the folder under $root. A worktree shares its main checkout's STATE.md.
proj=$(git -C "$cwd" rev-parse --show-toplevel 2>/dev/null)
tree="$proj"
if [ -z "$proj" ]; then
  case "$cwd" in "$root"/*) proj="$root/$(cut -d/ -f1 <<<"${cwd#"$root"/}")"; tree="$proj" ;; *) exit 0 ;; esac
elif [ ! -f "$proj/.claude/team/STATE.md" ]; then
  common=$(cd "$cwd" && cd "$(git rev-parse --git-common-dir)" && pwd -P)
  [ "$(basename "$common")" = .git ] && proj=$(dirname "$common")
fi
state="$proj/.claude/team/STATE.md"

if [ ! -f "$state" ]; then
  case "$cwd" in "$root"/*) ;; *) exit 0 ;; esac
  [ "$event" = "UserPromptSubmit" ] && echo "zstack: no .claude/team/STATE.md in $proj. Project work here uses zstack; run /z first unless this is a small one-off (Solo) task."
  exit 0
fi

if [ "$event" = "UserPromptSubmit" ]; then
  # A session started elsewhere never got the resume block: give the Next action once.
  sid=$(jq -r '.session_id // empty' <<<"$input" | tr -cd 'A-Za-z0-9-')
  mark="${TMPDIR:-/tmp}/zstack-seen-$sid-$(cksum <<<"$proj" | cut -d' ' -f1)"
  started=$(cd "${CLAUDE_PROJECT_DIR:-$cwd}" 2>/dev/null && git rev-parse --show-toplevel 2>/dev/null)
  if [ -n "$sid" ] && [ "$started" != "$tree" ] && [ ! -e "$mark" ]; then
    : > "$mark"; echo "zstack: saved state in $state"; grep -E '^(Stage|Branch)' "$state"
    awk '/^## Next action/{f=1;print;next} f&&/^## /{exit} f' "$state" | head -c 800
  fi
  n=$(grep -c '^## Next action' "$state")
  if [ "$n" != 1 ] || grep -q '^Next action:' "$state"; then
    echo "zstack: STATE.md needs exactly one '## Next action' section (found $n); overwrite it, never append another."
  fi
fi

age=$(( ( $(date +%s) - $(stat -c %Y "$state" 2>/dev/null || stat -f %m "$state") ) / 60 ))
[ "$age" -lt 30 ] && exit 0
# only due if project files changed since the last checkpoint
changed=$(find "$tree" -newer "$state" -type f -not -path '*/node_modules/*' -not -path '*/.git/*' \
  -not -path '*/.claude/team/*' -not -path '*/dist/*' -not -path '*/.venv/*' -not -path '*/.next/*' -print -quit 2>/dev/null)
[ -z "$changed" ] && exit 0
msg="Checkpoint due: STATE.md last saved ${age} min ago. Checkpoint now (see Checkpoints in ${CLAUDE_PLUGIN_ROOT:-${CLAUDE_HOME:-$HOME/.claude}}/skills/z/README.md): update STATE.md + your role logs, then a local WIP commit (not on main, no push)."
if [ "$event" = "Stop" ]; then
  [ "$(jq -r '.stop_hook_active // false' <<<"$input")" = "true" ] && exit 0
  echo "$msg" >&2; exit 2
fi
echo "$msg"
