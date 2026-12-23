---
name: z-review
description: zstack stage 4. Check the finished change with one review pass — reviewer, security-auditor and tester in parallel — and route real findings back to the writer. Use after z-build.
---

# z-review

**Thesis projects** (`Type: thesis` in STATE.md): follow the Review row and the rules in `${CLAUDE_PLUGIN_ROOT}/skills/z/THESIS.md` instead of the steps below.

1. Run the gate check from `${CLAUDE_PLUGIN_ROOT}/skills/z/FALLBACKS.md` (or gstack `gstack-gate-diff <base-branch>` if installed; read-only; lists weakened gates: removed/skipped tests, relaxed timeouts or thresholds, suppressions, swallowed exceptions, env sniffing, `--no-verify`). Then launch `reviewer`, `security-auditor` and `tester` **in parallel** on the diff, each with the acceptance criteria (give the reviewer the plan's data-integrity risks for its stateful-change checklist, and the gate-diff listing; tell the reviewer and auditor that the tester is running, so they cite the lead's `Verify:` run instead of running tests). Brief the tester with its caps (10 minutes per command, ≤10 mutants); if its log hasn't grown in 20 min, stop it, relaunch once for the unfinished criteria, then report those as not run. This is the default review; don't also run an optional `/review` (it runs its own reviewers and auto-fixes code, which breaks the one-writer rule).
2. Use an optional external reviewer (gstack `/review`, `/cso`) *instead* only if the user asks for it, and tell it to report only, no auto-fix. For auth, payments, secrets or uploads, add a security pass as a report.
3. Merge findings (a first-pass dedupe of long reports can go to `local-llm`; verify before acting), drop duplicates and anything not tied to concrete code. Grade each on one scale: **P1** = data loss, exploitable security, crash; **P2** = wrong behaviour in plausible use; **P3** = hardening, unlikely edge, defense-in-depth. Only P1/P2 go to the implementer (or the owning teammate; the lead in Solo) — reviewers never fix. Each P1/P2 brief names where the bad value or state is first created and who else consumes it: fix it there, or log why not. A fix that fits in one function or one CSS rule may be made by the lead, but it still gets a red-first regression test, and the `reviewer` re-checks `git diff <last-reviewed>..HEAD`; the lead never self-checks its own fix. P3 goes to `TODOS.md` (or the owning task's notes) unless the user promotes it.
   - **Re-checks** get `git diff <last-reviewed>..HEAD` plus the list of fixed items, and report only (a) items not fixed and (b) bugs the fix introduced. A new finding in untouched code is P3 unless it is P1.
   - **At most 2 fix rounds.** After that, ask the user whether to move on with the rest logged (`Autonomy: full`: move on, log the rest, and say so). An open P1 means stop and ask the user, in either mode.
   - Once all three have reported, the lead logs the reviewer's and auditor's reports and commits the tester's new test files and `TODOS.md`.
4. **Last gate.** Once the fix rounds are done, run the pre-PR review against the base branch (`judge` once; see `/z` rules). Grade what the judge confirms on the same P1–P3 scale. Its P1/P2 fixes get one round: the writer fixes, the `reviewer` re-checks the fix diff, and an open P1 after that means stop and ask.
5. Log what was found and fixed in STATE.md. Set `Stage: test`, Next action `/z-test`.
