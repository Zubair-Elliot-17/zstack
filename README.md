# zstack

**A sprint for Claude Code: Think → Plan → Build → Review → Test → Ship → Reflect.**

zstack turns Claude Code into a small software team with a memory. You type `/z` in a project, and it works out where things stand, syncs any merged PRs, and runs the next step: planning, building, reviewing, testing or shipping. Progress lives in a plain `STATE.md` file, so work survives a closed terminal, a crash or a new session.

It's built from plain Markdown skills and agent definitions. You can read each one in a minute and change it in two.

```
 /z ──► think ──► plan ──► build ──► review ──► test ──► ship ──► reflect
  │                                                        ▲
  └──────────────► iterate (quick lane: fix → verify → PR) ┘
```

---

## Quick start

You need [Claude Code](https://docs.claude.com/en/docs/claude-code), `git`, `gh` (logged in), `jq` and `python3`. No other skill or tool is needed. Your project needs a GitHub remote and at least one commit.

```bash
claude plugin marketplace add Zubair-Elliot-17/zstack
claude plugin install zstack@zstack
cd ~/my-app   # a git project with a GitHub remote
claude
```

Then, inside Claude Code:

```text
> /zstack:z build a habit tracker with streaks
```

`/zstack:z` creates `.claude/team/STATE.md` (kept out of git), picks the full sprint or the quick lane, and starts working. Close the terminal whenever you like: a new session loads the saved state automatically, and `/zstack:z` resumes at the *Next action*. For a one-off fix, `/zstack:z-iterate fix the footer overlap on mobile` goes straight to a verified PR. Run `/zstack:z doctor` to check requirements and optional tools. Hooks, Linux notes and optional tools are under [Install](#install). (Skill names below are shown without the `zstack:` prefix.)

**It decides and delivers by default** (`Autonomy: full`; Claude Code's own permission prompts still apply, so use `claude --permission-mode auto` to run unattended): it commits, pushes a feature branch and opens a PR on its own. Merging and deploying still need your OK. Say "guided" to approve each step. The `researcher` also opens a few browser tabs to show its sources. A full sprint runs several agents, mostly on your main model, so try a small `/zstack:z-iterate` fix first.

---

## See it work

`/zstack:z doctor` checks the requirements and lists the optional tools it found (a snapshot from one machine; yours will differ):

```text
zstack requires:
  present   git                    branches, PRs
  present   jq                     hooks (guards and checkpoint nudges are off without it)
  present   python3                asks before merge or push to main
  present   gh login               PRs and sync
zstack optional tools (built-in steps cover anything missing):
  present   gstack                 /office-hours, /ship, /qa-only, /retro...
  present   ponytail               stricter smallest-change rule
  present   mattpocock-skills      tdd, diagnosing-bugs
  present   ollama                 local-review, local-llm
  missing   playwright             z-test UI screenshots
```

Between roles, progress lives in `.claude/team/STATE.md`. An example, mid-sprint (some template fields left out):

```markdown
# Team state

Last updated: 2026-11-18 14:20 by lead
Type: code
Autonomy: full
Lane: sprint
Mode: Pipeline
Verify: npm test && npm run build
Stage: review
Branch / PR: feat/streaks (#4, CI green)
Running: none

## Next action
Run /zstack:z-review on 3f2a1c9, route confirmed findings to implementer, then /zstack:z-test.

## Goal
Habit tracker with daily check-ins and streaks. Out: accounts, reminders.

## Tasks
| # | Task                  | Owner       | Status | Notes           |
|---|-----------------------|-------------|--------|-----------------|
| 1 | Streak model + tests  | implementer | done   | 3f2a1c9         |
| 2 | Daily check-in screen | implementer | done   | src/CheckIn.tsx |

## Decisions
- 2026-11-18 Store streaks per user, not per habit (simpler, matches the spec)
```

When you open a new session in that project, a hook loads this file, so the lead resumes from *Next action*. Roles that were running are gone and get respawned.

---

## Why

Coding agents are fast but forgetful. Long tasks drift, "tests pass" gets claimed without running them, and when a session ends, its context is gone. zstack fixes this with a few simple rules:

- **One source of truth.** `.claude/team/STATE.md` records the stage, the task list, the decisions and the single *Next action*. A hook loads it at the start of every session.
- **Claims need evidence.** A role saying "done" is only a claim until the lead re-runs the check and sees the output. Deleting a test or loosening a threshold needs your OK by name.
- **One writer per file.** Agents run in parallel only on work that's actually independent.
- **You own direction and merges.** With `Autonomy: full`, the lead makes every other call, logs why, and shows you finished results instead of asking questions.
- **Checkpoints.** STATE.md, role logs and a local WIP commit after every stage and every 30 minutes.

## The sprint

| Stage | Command | Who works | What comes out |
|---|---|---|---|
| Think | `/z-think` | researcher | research notes, design doc |
| Plan | `/z-plan` | planner | spec + ordered task list, frozen acceptance criteria |
| Build | `/z-build` | implementer (or frontend-dev + backend-dev in parallel) | code + tests, role logs |
| Review | `/z-review` | reviewer + security-auditor + tester, in parallel | findings routed back to the writer |
| Test | `/z-test` | tester | QA report, screenshots at 1440 / 390 / 320 px in Chromium + WebKit |
| Ship | `/z-ship` | lead | PR, post-merge check, deploy check on request |
| Reflect | `/z-reflect` | researcher | retro, learnings, proposed team improvements |
| **Iterate** | `/z-iterate` | lead (+ reviewer) | one fix or tweak → one verified PR |

Most day-to-day work, like fixes, design tweaks and small sites, goes through the **quick lane**, `/z-iterate`. It runs sync → branch → change → verify → self-review → PR with the same honesty rules and less ceremony. New products and changes that touch data, auth or several modules get the full sprint.

There's also a **thesis mode** (`Type: thesis` in STATE.md) that runs the same stages with academic checks: evidence verified against sources, an examiner rubric and a submission gate. See [`skills/z/THESIS.md`](skills/z/THESIS.md).

## The team

Eleven roles in [`agents/`](agents/):

| Role | Job |
|---|---|
| `planner` | Turns a request into a spec and a task list. Read-only. |
| `implementer` | The only writer in Pipeline mode. Works through tasks test-first. |
| `frontend-dev` / `backend-dev` | Parallel writers in Team mode, each owning separate files. |
| `reviewer` | Correctness, design and code quality on the finished diff. |
| `security-auditor` | Auth, input handling, secrets, injection. Findings tagged P1–P3. |
| `tester` | Checks the change against the acceptance criteria and writes missing tests. |
| `researcher` | Tech choices, "is there a better way", and periodic reviews of the team itself. |
| `scout` | Finds where things are. Read-only, returns `file:line` only. Runs on Haiku. |
| `local-review` | Cheap first pass on the branch diff by a local Ollama model (code files only; docs go straight to the judge). Runs on Haiku. |
| `judge` | Adversarial reviewer: assumes the diff is wrong, one line per finding. Runs on Sonnet. A hook (`hooks/git-readonly.sh`) limits its Bash to `git diff`, `status`, `log` and `show`. |

Before a PR is opened, the stages run `judge` on the branch diff. `local-review` is an optional first pass you can ask for. Everyone who writes code follows the built-in smallest-change rule ([Ponytail](https://github.com/DietrichGebert/ponytail) replaces it if installed), and every plan says what the change does for user, developer and agent experience. These rules live in [`skills/z/SKILL.md`](skills/z/SKILL.md).

### Model tiers (optional)

`scout`, `local-review` and `judge` pin their own model. The other eight roles use `model: inherit`, so they follow your main session. To plan on Opus, build on Sonnet and send any role without a model to Haiku, add this to `~/.claude/settings.json`:

```json
{
  "model": "opusplan",
  "env": { "CLAUDE_CODE_SUBAGENT_MODEL": "haiku" }
}
```

A role's own `model:` line wins over that variable (Claude Code v2.1.251 or later), so give any role you add an explicit `model:`.

The lead (your main Claude Code session) picks the lightest mode that fits: **Solo** for small tasks, **Pipeline** (planner → implementer → reviewers) for most features, or **Team** (parallel teammates) when the work splits cleanly by file.

## Install

Requirements: [Claude Code](https://docs.claude.com/en/docs/claude-code), `git`, `gh` (logged in) and `jq`. The hooks run on macOS and Linux; they also ask for your OK before a shell command merges, pushes to `main` or uses `--no-verify` (a backstop, not a replacement for branch protection; merges through MCP tools or scripts are not seen).

Install it as a Claude Code plugin:

```bash
claude plugin marketplace add Zubair-Elliot-17/zstack
claude plugin install zstack@zstack
```

The skills are then namespaced: run `/zstack:z` to start (or resume) a sprint. The hooks load by themselves:

- **`team-resume.sh`** (SessionStart) loads the saved STATE.md and the latest role-log entries, so a new session picks up where the last one stopped.
- **`zstack-guard.sh`** (UserPromptSubmit + Stop) nudges you into `/zstack:z` for projects under `~/claude-work/projects/` (override with `ZSTACK_PROJECTS`) and, in any project with a STATE.md, asks for a checkpoint when STATE.md is more than 30 minutes old and files have changed.
- **`git-readonly.sh`** (PreToolUse on Bash) limits the `judge` and `local-review` roles to read-only git commands. It lets every other agent and your main session through.

Without the plugin system, `./install.sh` copies everything into `~/.claude` (names are then un-namespaced: `/z`) and prints the hook block to merge into `settings.json`.

### Works best with (optional)

Nothing here is required. Every stage has a built-in version (`skills/z/FALLBACKS.md`) and these replace it when installed. Run `/zstack:z doctor` to see what you have:

- [gstack](https://github.com/garrytan/gstack): `/office-hours`, `/autoplan`, `/qa-only`, `/ship`, `/retro`, `/learn`
- [`ponytail`](https://github.com/DietrichGebert/ponytail) (DietrichGebert, MIT): a stricter "smallest change" rule for every role that writes code; [`mattpocock-skills`](https://github.com/mattpocock/skills) (Matt Pocock, MIT): `tdd`, `diagnosing-bugs`
- Skills the agents use when present: `coding-standards`, `react-patterns`, `api-design`, `frontend-a11y`, `postgres-patterns`
- [Playwright](https://playwright.dev/python/) for `skills/z-test/shots.py`
- Xcode Command Line Tools and Accessibility for your terminal, for `team-templates/macui/` (synthetic UI QA of native Mac apps; see its README)
- [Ollama](https://ollama.com) for the local model. Download the two models zstack uses: `ollama pull qwen3.5:9b` (first-pass code review in `scripts/ollama-review.sh`; set `OLLAMA_REVIEW_MODEL` to use another model) and `ollama pull qwen3.5:4b` (log and page summaries in `scripts/local-llm`). With the manual install, put the helper on your PATH (plugin users: the script is `scripts/local-llm` inside the plugin folder): `mkdir -p ~/.local/bin && ln -s ~/.claude/scripts/local-llm ~/.local/bin/local-llm`. It needs `jq` and `curl`; `--url` uses macOS `textutil` and `--yt` needs `yt-dlp`. Without Ollama or the model, `local-review` prints why it skipped and you go straight to `judge`, and Claude reads long logs itself.

## Make it yours

Every stage is one short `SKILL.md` under `skills/z-*`, and every role is one Markdown file under `agents/`. With the plugin install, edit a fork and add it as your marketplace; editing the installed copy is lost on update. To change a built-in step, edit `skills/z/FALLBACKS.md`. To change how strict a reviewer is, edit `agents/reviewer.md`. **Forking is encouraged.** The design notes are in [`skills/z/README.md`](skills/z/README.md).

## Contributing

Pull requests are welcome. `main` is protected, and every PR needs the maintainer's approving review before it can merge. See [CONTRIBUTING.md](CONTRIBUTING.md).

## License

[MIT](LICENSE)
