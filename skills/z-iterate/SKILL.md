---
name: z-iterate
description: zstack quick lane. One small change or piece of user feedback on a project (a fix, a tweak, a layout or animation change, a small feature in existing files) taken straight to a PR — sync, branch, change, verify, self-review, PR. Use for "fix X", "I don't like Y", screenshots of a bug, post-ship tweaks, and small sites; use the full sprint (/z-think) for new products or changes to data, auth or several modules.
---

# z-iterate

Most day-to-day work is this loop: one change, one PR. It keeps the honesty rules of the sprint without its ceremony.

**Use the full sprint instead** when the change adds a data model or state, touches auth, payments, secrets or uploads, spans more than one module, or would take more than about an hour. Say which lane you picked in one line.

1. **Sync** (the user's uncommitted changes in the tree: only `git fetch`, and do step 3 in a worktree from `origin/main`; no STATE.md yet: do `/z` step 1's setup first; `main` below means the default branch; `/z` step 1 does this on resume): `git fetch`, record PRs merged since STATE.md (`gh pr list --state merged --limit 10`), `git switch main && git pull`, delete merged local branches and worktrees. Read the user's own commits first so you never redo their work.
2. **Scope in one line** in STATE.md Tasks: what changes, what must not. If the request reads as both a small and a large job, take the reading the user's words support and state it in your reply.
3. **Branch** from main (`fix/<slug>`, `feat/<slug>`). If an earlier PR is still open, branch from main when independent, or stack on it (see z-build's stacking rule) and say so in the PR body; use a worktree (`../<repo>-<slug>`) when the main checkout holds unmerged work.
4. **Change it.** Apply the user's saved preferences that fit (Claude Code memory or CLAUDE.md: UI conventions, comment style). Bug: find the root cause first ("Investigate" in `${CLAUDE_PLUGIN_ROOT}/skills/z/FALLBACKS.md` if it resists a quick fix). Add or update a test when the project has tests.
5. **Verify yourself** and keep the evidence (command + result, or screenshot paths):
   - project checks: typecheck, lint, tests, build;
   - a test that also fails on the base branch: record the base SHA and command and add a `TODOS.md` entry (fix it next if it has failed before); any required check you skipped is listed as `NOT RUN: <check>, <why>` in the PR and STATE.md;
   - UI changes: the `z-test` UI checks (desktop + 390px phone, Chromium + WebKit, every section, 0 console errors), compared with main so untouched sections did not change (a shared CSS class can break a section nobody touched).
6. **Self-review.** Commit first, and commit each fix round before a re-check. Read your own diff. More than a few lines of logic, or anything you are unsure about: one `reviewer` agent on the diff (add `security-auditor` for input handling). Fix P1/P2 yourself, log P3s. Then the pre-PR review against main (`judge`; see `/z` rules). If a judge fix changes logic, one `reviewer` checks only `git diff <judged-sha>..HEAD`. Deleting or reseeding data gets `reviewer` plus `security-auditor`.
7. **PR.** Re-run the project checks on the final commit (clean tree) and put `Verify: green @<sha>` in the body. Push the branch (commits carry no Claude attribution), open the PR with what changed, why, how it was verified, and one line `Review: judge @<sha>, re-check @<sha> | none needed`. Merging stays with the user (auto mode blocks it): give the PR link in one line.
8. **Don't idle.** If more feedback is queued, start it now (step 3) instead of waiting for the merge. Log each PR in STATE.md Decisions and Tasks; keep `Stage: iterate`.
