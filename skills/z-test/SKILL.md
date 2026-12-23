---
name: z-test
description: zstack stage 5. Prove the change works for real — a report-only QA pass against the running app (browser, API, CLI) plus the tester's acceptance-criteria results. Use after z-review.
---

# z-test

**Thesis projects** (`Type: thesis` in STATE.md): follow the Test row and the rules in `${CLAUDE_PLUGIN_ROOT}/skills/z/THESIS.md` instead of the steps below.

1. Start the app or point at a preview URL. Run "QA" from `${CLAUDE_PLUGIN_ROOT}/skills/z/FALLBACKS.md` on the changed behaviour (gstack `/qa-only` instead, if installed; report only, as a fixing QA run would break the one-writer rule).
   First re-run `Verify:` on HEAD, and the `tester` on criteria whose files changed since their SHA.
   **UI checks** (any page change; many UI bugs show up only on a phone or in Safari):
   - Widths 1440, 390 and 320; Chromium and WebKit. Needs Playwright with WebKit (`pip install playwright && playwright install chromium webkit`; launch with `p.webkit.launch()`).
   - A full-page screenshot of every section plus the console log on both engines; no horizontal overflow at phone widths; reduced motion still usable.
   - Compare with the same shots from main, so a change in one section that breaks another (a CSS class reused in two sections is the classic case) is caught before the user sees it.
   - Look at the screenshots yourself before calling it done; list their paths in the QA report.
   **Native Mac app, or criteria no tool can drive** (permission prompts, VoiceOver, hardware): follow `${CLAUDE_PLUGIN_ROOT}/skills/z-test/macos.md`.
   Screenshot script for web UI: `${CLAUDE_PLUGIN_ROOT}/skills/z-test/shots.py`.
2. Confirm each acceptance criterion has a passing test (from the `tester`), judged against the approved criteria: `diff .claude/team/plan-<milestone>.approved.md .claude/team/plan-<milestone>.md`. A criterion edited without a matching user-approved Decision counts as failed ("spec editing as progress"). Every failure goes to the implementer or owning teammate to fix, then a `reviewer` re-check of the fix diff and a re-run of the failed criteria, staying in z-test (not through z-review again). At most 2 such rounds; an open P1 after that means stop and ask the user, in either autonomy mode; other failures still open: `guided` asks, `full` logs them and lists them as FAIL in the PR. A one-function or one-CSS-rule fix may be the lead's, with a red-first test that reproduces the bug at the width/engine where QA saw it. Record each criterion as PASS @ <sha>, DOWNGRADED, FAIL, or CARRIED @ <older sha> (only when it cannot be re-run, with the reason, e.g. "dev DB down"). A PASS is stale once any file it covers changes after its SHA: re-run it, or mark it CARRIED if it cannot be re-run. List CARRIED ones in STATE.md and the PR body; with `Autonomy: full` you may ship with them, but say so.
   A criterion proved at a weaker level than its `proof:` tag (e.g. unit where e2e was planned) is recorded as DOWNGRADED and needs a logged Decision or a follow-up test; it is not a plain PASS.
3. Record the QA report path and pass/fail per criterion in STATE.md. Set `Stage: ship`, Next action `/z-ship`.
