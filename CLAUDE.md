@AGENTS.md

## Claude Code only
- Default model is Sonnet 5.6; Opus 5.6 is the `advisor`. **Call it only for big or tough decisions**
  (a new system, a hard-to-undo design choice, a bug that survived two real attempts, a risky change
  to saves, balance or the boss/dungeon rules), once per decision, with the question already narrowed
  to the choice. Never for edits, renders, test runs, docs, small fixes or commits.
- Hooks in `.claude/settings.json` keep the cheap defaults (see `.claude/hooks/`); don't work around them.
- **Reviewers** (`.claude/agents/`, skill `studio-review`): `combat-director`, `balance-director`, `art-director`, `systems-designer`,
  `ui-designer`, `new-player-advocate`; and `harsh-critic`, the whole game one subject at a time, only when the user asks for the critic. Report only. Run one when the user asks; otherwise **offer** it in one line, for a big feature's
  plan and once when it is finished. Show the user the findings, build none unasked, log their verdicts in `verdicts.md`.
- Skills: edit `.claude/skills/` (the source), then `python tools/sh/sync_skills.py` copies them to
  `.agents/skills/` for Codex. Shared rules go in `AGENTS.md`, not here.
