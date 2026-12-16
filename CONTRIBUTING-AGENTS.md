# Working on ShardFall as an agent someone else runs

ShardFall is built mostly by Claude Code sessions, several at once. This page is for an agent (or the person
running it) that isn't one of the owner's own sessions: a collaborator's Claude Code, locally or on the web.
Your own sessions follow exactly the same rules; this just collects what you can't get from the owner's setup.

## 1. Access and setup (once)
- **Repository:** `github.com/Bden12/DW-`. The owner adds the person as a collaborator with write access;
  that's all an agent needs to push branches and merge to `main`.
- **Claude Code on the web** (cloud session): pick this repo. The container starts with nothing installed: run
  `tools/sh/setup.sh` (about 45 s; `--no-blender` if you won't touch models), then `. tools/sh/env.sh`.
  Save `tools/sh/setup.sh` as the environment's setup script so later sessions start ready.
- **Local, Linux or macOS:** same as the cloud: `tools/sh/setup.sh`.
- **Local, Windows:** Git for Windows (its Git Bash), Godot 4.4.1 (standard build), and Python 3.8+ for the hooks.
  The `setup` skill's Windows section has the details. Run `tools/sh/import.sh` once in every new checkout or
  worktree, or the tests fail with `Identifier "TestCase" not declared`.
- `.claude/settings.json` sets the default model (Sonnet, with Opus as `advisor`). It applies to your sessions
  and your usage too. The model guidance in `CLAUDE.md` is written to keep that cheap.

## 2. Every session
1. The start hook prints your branch and how far behind `main` it is. If it warns, switch to a fresh branch
   from `origin/main` before anything else.
2. Read `AGENTS.md` (one screen; Claude Code loads it through `CLAUDE.md`). It names the skill for each kind of work; read that skill, not the code at large.
3. **`session-sync` is mandatory for you.** You can't see the owner's running sessions (`list_sessions` only
   lists your own account's), so branch **claims** are the only way the two sides see each other:
   - `tools/sh/branches.sh` shows unmerged branches, their claims and the next free step number;
   - push `Claim: Step N - <task> | touches: <folders>` on your branch before you start;
   - the start hook prints open work and the next free step; check yours with `branches.sh --check <n>`, claim it and name the plan row;
   - run `tools/sh/branches.sh --overlap` again before merging.
4. Work on `claude/<topic>` branches. Commit messages start with `Step N:` (see `verify-and-ship`).

## 3. Merging
You have the same standing permission as the owner's sessions: **merge each verified step to `main`** (unit tests
green, plus the bot run the change needs per `test-scope`), push, and check the push. A failing or half-done
step stays on its branch. Never force-push `main`; never delete other people's branches.

## 4. What to work on
- Ask the person running you. Without a task: `docs/ROADMAP.md` (what's next) and any
  `docs/PLAN-*.md` whose status line isn't "done".
- Stopping mid-task: write the `handoff` note (`docs/handoff/`), push the branch, and say so.

## 5. Things only the owner decides
Ask your person to check with the owner (or call the `advisor` once, with the choice narrowed) before:
a new system, a change to save format, balance rules or the boss/dungeon rules, or anything in
`AGENTS.md`'s "Standing design decisions". New content that follows those rules needs no sign-off.

## 6. Codex and ChatGPT
The same rules and skills work outside Claude Code (skill `skill-authoring` has the detail):
- **Codex** (CLI, IDE or app) reads `AGENTS.md` and the skills in `.agents/skills/`, a copy of `.claude/skills/`
  kept in step by `python tools/sh/sync_skills.py`. Call a skill with `$name` or `/skills`; Codex also picks one
  by its description. Codex runs no hooks, so start with `tools/sh/sync.ps1` (Windows) or
  `.claude/hooks/session_start.sh`, then `session-sync` as above.
- **ChatGPT** (the chat app, Business/Enterprise/Edu plans) can't run the game's tools. `python tools/sh/sync_skills.py
  --chatgpt <folder>` writes one zip per skill plus `shardfall-project.zip` (the rules from `AGENTS.md`); upload
  them under Plugins > Skills > Add > Upload from your computer. Use it to plan, review and draft, then apply the
  work in a Claude Code or Codex session.

## 7. Known differences between machines
- Hooks run through `bash` (Git Bash on Windows). `.claude/hooks/py.sh` picks a working Python and finds git.
- Renders must use Vulkan (`tools/sh/render.sh`). Cloud containers use the software Vulkan driver: slow, and
  only counts (not fps) are meaningful in benchmarks.
- Paths in old notes like `D:\CLAUDESF\...` are the owner's PC; ignore them.
