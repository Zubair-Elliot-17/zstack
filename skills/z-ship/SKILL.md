---
name: z-ship
description: zstack stage 6. Ship the change — open the PR, then deploy and watch when the user asks. Use after z-test.
---

# z-ship

**Thesis projects** (`Type: thesis` in STATE.md): follow the Ship row and the rules in `${CLAUDE_PLUGIN_ROOT}/skills/z/THESIS.md` instead of the steps below.

1. `Autonomy: guided`: ask the user before pushing. `full`: pushing the feature branch and opening the PR is pre-approved (never main). Then follow "Ship checklist" in `${CLAUDE_PLUGIN_ROOT}/skills/z/FALLBACKS.md` (or gstack `/ship` if installed and the repo suits it). Follow the user's commit rules (no Claude attribution).
   - Using gstack `/ship`? Check known ship blockers first (learnings lines whose `cue:` is about shipping). If the repo has no `.github/workflows/*.yml` or no JS/TS test runner (see STATE.md `Stack:`), skip it: its pregate can't map test lanes there. The built-in checklist is always valid: run the `Verify:` commands on the branch head, push, open the PR with each approved criterion as PASS / MANUAL-PASS / DOWNGRADED / CARRIED @ sha in the body (pending manual rows as a `- [ ]` checklist under "Manual QA not run", PR kept draft while any are pending), and check README and docs against the diff yourself. For other blocked repos, try /ship once per sprint and bypass the same way only if it really blocks.
   - (gstack only) /ship's plan completion audit can't see `.claude/team/` and silently skips with "no plan". Publish the approved plan where it looks: `eval "$(~/.claude/skills/gstack/bin/gstack-slug)"; { echo "Branch: $BRANCH"; cat .claude/team/plan-<milestone>.approved.md; } > ~/.gstack/projects/$SLUG/zstack-plan-$BRANCH.md`, then pick it at /ship's plan question.
   - **Triage /ship findings once**, before any fix. Fix now: correctness, data loss, security or concurrency. Everything else goes to `TODOS.md` by default; the user can promote items.
   - Fix-now items go to the `implementer` (not the lead or /ship's auto-fix), each with a red-first regression test; the `reviewer` then re-checks only the fix diff.
   - At most 2 /ship cycles. After that, ask the user whether to ship with the rest logged as TODOs (`full`: ship with them logged and say so).
   - **Public showcase projects** (only if STATE.md says so): README case study in the user's voice; a walkthrough video (e.g. `/repo-video`) linked from the README; `main` protected (PRs required, CI or deploy check required and up to date, admins included, no force-push); live URL checked with 0 console errors. Do them in the first ship, not on request.
2. Merging and deploying need a separate OK. Auto mode blocks merging a PR no human approved, by design: don't attempt it unless the user told you to merge, and never add an allow rule. When handing over the merge, say "N manual rows (~M min) not run; merging carries them" if any are pending. Give the user the PR link, or `gh pr merge <n> --squash --delete-branch` if the repo is squash-only (squash keeps `wip:` commits off main). Deploy and post-deploy checks (gstack `/land-and-deploy`, `/canary` if installed) when asked.
   - If the user keeps repos squash-only, set new repos the same way when you create them. If `gh repo view --json mergeCommitAllowed,rebaseMergeAllowed` shows either allowed, ask the user to make it squash-only: `gh repo edit --enable-merge-commit=false --enable-rebase-merge=false --delete-branch-on-merge`.
3. **After the merge, check every run on the merge commit**, not just the PR's checks: `gh run list --commit <merge-sha>` (deploy-triggered workflows such as smoke checks never show on the PR). Any failed run blocks reflect until it is explained or fixed. Summarise long CI logs with `local-llm` first.
   Record PR link, CI status and deploy result in STATE.md. Set `Stage: reflect`, Next action `/z-reflect`. Later feedback on the shipped work goes through `/z-iterate`.
