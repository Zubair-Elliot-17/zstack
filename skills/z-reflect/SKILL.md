---
name: z-reflect
description: zstack stage 7. Learn from the sprint and improve the team — retro, learnings, plus a researcher review of the team. Use after shipping a milestone.
---

# z-reflect

**Thesis projects** (`Type: thesis` in STATE.md): follow the Reflect row and the rules in `${CLAUDE_PLUGIN_ROOT}/skills/z/THESIS.md` instead of the steps below.

1. Follow "Retro" in `${CLAUDE_PLUGIN_ROOT}/skills/z/FALLBACKS.md` (gstack `/retro` if installed) for what shipped and what slowed us down (summarise its raw metrics and the role logs with `local-llm` first); save durable project lessons to learnings (`/learn` if gstack is installed), in the format under "Learnings" in `FALLBACKS.md`.
   Build it from this sprint's own data: `date`-stamped role-log entries, gate runs and fix rounds, plus stage times and the first stage that caught each defect where the logs record them; roles stamp log headers with `date`, never guess times.
2. Ask the `researcher` to review the team against this sprint and current research, appending proposals to `~/.claude/research/team-improvements.md`. Each proposal names the moment in this sprint (log entry, gate run, finding) or the source that motivates it, and uses the cheapest form that works: hook or script for a mechanical check, skill or agent file for a triggered procedure, always-on text (CLAUDE.md) last. "No change" is a valid result.
3. **Probe** the one top proposal per sprint that changes how an agent behaves, before showing it (the others are `untested`):
   - pick a past task from this sprint where the problem showed, and its starting SHA. Only code or review work whose checks run locally: no ship or sync steps, migrations or external calls;
   - make two throwaway clones at that SHA (`git clone`, then `git remote remove origin`; a worktree would share branches and remotes), installing dependencies but never copying `.env`;
   - run the task in each with a fresh general-purpose subagent, not the role itself (a role loads its installed file). Paste into both briefs the whole role or skill file as its instructions (current in one, proposed in the other), plus the task text, acceptance criteria and `Verify:` commands. Tell both: work only inside the clone, never push, fetch or switch branches, write no STATE or logs;
   - a third fresh subagent compares the two outputs as A and B, in random order, not told which is the change, against what the task asked for;
   - keep the proposal only if the changed run is better; a tie means no change. Mark a loser or tie `rejected` with why. Delete the clones.
   One pair of runs is weak evidence, so say so. Mark a proposal `untested` when it can't be probed: no such past task, a task that needs more than the clone, or always-on text (CLAUDE.md), which subagents load anyway. Check a hook or script by running it on a sample input instead.
4. Show the user the proposals with their probe result. Apply only the ones they approve (agents, skills, zstack stages or CLAUDE.md), and mark each `applied` or `rejected` with a one-line why so it isn't proposed again. Skip steps 1–4 for quick-lane work (z-iterate PRs); run them once per milestone or roughly weekly.
5. Archive the sprint: `mv .claude/team/STATE.md .claude/team/STATE-<milestone>.md`, start a fresh STATE.md from the template with `Previous sprint: STATE-<milestone>.md`, and carry over only open TODOs and live URLs. Set Next action to the next milestone's `/z-think`, or `Stage: iterate` with "waiting on user feedback" when nothing is planned.
