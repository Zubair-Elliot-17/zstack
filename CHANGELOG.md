# Changelog

All notable changes are listed here. Format: [Keep a Changelog](https://keepachangelog.com/en/1.1.0/); versions follow [Semantic Versioning](https://semver.org/).

## [Unreleased]

### Fixed (third review round)
- Work already in the tree when zstack starts is never committed, stashed or discarded.

### Fixed (second review round)
- The ask-before-merge check now parses commands (`hooks/ask-risky.py`, needs `python3`): it catches `--no-verify`/`-n` after a message and more ways to push `main` or merge, without prompting on text that only mentions them.
- Checkpoint ignores git-ignored files; resume shows the newest log lines and skips committed team files; a "Next action:" appended mid-line is flagged.
- Quick lane re-verifies the final commit; mutation runs in a throwaway clone; the last review gate has an exit; no merge without a review of the head.

### Changed
- `local-review` is opt-in; the pre-PR review is `judge`. macOS QA steps moved to `skills/z-test/macos.md`; research only for real questions; one probe per sprint.
- README and `doctor` say what zstack requires and that it pushes and opens PRs by default; the tester no longer needs a `timeout` command.

### Fixed
- Sprint lane works on a feature branch; only the lead's log counts as a green gate; judge fixes that change logic are re-checked; fix loops are capped; the plan is reviewed after it is drafted.
- Hooks: work from git worktrees and in any folder with a STATE.md, run on Linux, flag a duplicate or missing Next action, ignore a committed STATE.md, and ask before a merge, a push to `main` or `--no-verify`.
- The gate check catches `|| true`, `continue-on-error`, `@ts-nocheck` and more; `install.sh` keeps your first backup; an unusable local-review answer is no longer reported as clean.

### Added
- `z-reflect` probes a proposed team change on a past task (with and without it, judged blind) before suggesting it, and records rejected ones. Method adapted from [Harness²](https://github.com/google-research/harness2); no code copied.

### Changed
- Learnings are `cue | lesson | evidence` lines; a lesson without evidence isn't saved.

## [0.2.2] - 2026-11-18

### Changed
- README: "See it work" section with doctor output and an example STATE.md.

## [0.2.1] - 2026-11-18

### Changed
- README: 30-second quick start at the top.

## [0.2.0] - 2026-11-18

### Added
- Claude Code plugin packaging: `.claude-plugin/plugin.json` and `marketplace.json`, and `hooks/hooks.json` (install with `claude plugin install zstack@zstack`).
- `git-readonly.sh auto` mode: one PreToolUse hook restricts `judge` and `local-review` by agent type (plugin agents cannot carry their own hooks).
- `skills/z/FALLBACKS.md`: built-in versions of every external step (think, plan review, gate check, review, QA, investigate, ship checklist, learnings, retro) and the smallest-change rule.
- `/z doctor` (`scripts/doctor.sh`) lists optional tools present or missing; `scripts/check-skills.sh` and a CI job check the stages work with nothing else installed.

### Changed
- gstack, ponytail and mattpocock-skills are optional upgrades, credited in the README. Agents no longer preload any skill; thesis mode no longer needs academic-research-skills; Karpathy references removed.
- Skill and agent text refers to `${CLAUDE_PLUGIN_ROOT}`; `install.sh` rewrites it to the install folder for manual installs.

### Removed
- `sync.sh`: the repo is now the source of truth.

## [0.1.0]

First public release: the seven-stage sprint (`/z`, `/z-think` to `/z-reflect`), the `/z-iterate` quick lane, the agent team roles, resumable `STATE.md`, hooks, and the `install.sh` / `sync.sh` scripts.

[Unreleased]: https://github.com/Zubair-Elliot-17/zstack/compare/v0.2.2...HEAD
[0.2.2]: https://github.com/Zubair-Elliot-17/zstack/compare/v0.2.1...v0.2.2
[0.2.1]: https://github.com/Zubair-Elliot-17/zstack/compare/v0.2.0...v0.2.1
[0.2.0]: https://github.com/Zubair-Elliot-17/zstack/compare/v0.1.0...v0.2.0
[0.1.0]: https://github.com/Zubair-Elliot-17/zstack/releases/tag/v0.1.0
