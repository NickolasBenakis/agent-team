# agent-team

A product team of bb threads: one orchestrator and four specialist personas,
spawned into their own sidebar section with one command.

```
                 you
                  │
           🎯 Orchestrator ── .team/board.md
      ┌───────┬───┴────┬─────────┐
   🧭 PM   🎨 Design  🛠️ Fullstack  🧪 QA
```

| Persona | Skill | Leans on |
|---|---|---|
| 🎯 Orchestrator | `team-orchestrator` | routing, board, batching decisions for you |
| 🧭 PM | `team-pm` | idea-refine, grilling, discovery-process, discovery-interview-prep, research, to-spec, to-tickets, emil-product-thinking |
| 🎨 Design Engineer + Marketer | `team-design-engineer` | the emil-* skills |
| 🛠️ Fullstack Engineer | `team-fullstack` | factory/oneshot, codebase-design, improve-codebase-architecture, api-and-interface-design, tdd, source-driven-development, observability-and-instrumentation |
| 🧪 QA Engineer | `team-qa` | webapp-testing, exploratory-testing, break-it, security-testing, diagnosing-bugs, emil-prep-for-prod |

## Use it as a template

This repo is meant to be copied and changed. It runs on bb as shipped, and the
parts split cleanly if you use another harness:

| Part | Tied to bb? | To use it elsewhere |
|---|---|---|
| Persona skills (`skills/team-*`, `break-it`) | Lightly: they mention `bb thread tell` and bb worktrees | Keep the roles, `STATUS:` lines and `.team/` files; swap the messaging commands for your harness's |
| Vendored skills (`vendor/`) | No | Use as they are, or swap in your own picks |
| `skills/team-up/scripts/team-up.sh` | Yes: it spawns threads with the bb CLI | Rewrite it for however your harness starts and parents agents |
| `plugin/` | Yes: a bb plugin | Drop it; the team works without @-tag autocomplete |

Click **Use this template** on GitHub, then change the personas, the skills
each one leans on, and the limits in `team-orchestrator`. `DECISIONS.md`
records why each choice was made, so you know what you are undoing.

## Requirements

- [bb](https://getbb.app) 0.49 or newer, with the `bb` CLI on your PATH.
- [agent-playbook](https://github.com/NickolasBenakis/agent-playbook) for the
  `factory` and `oneshot` skills the Fullstack Engineer uses.
- Emil Kowalski's `emil-*` design skills, for the Design Engineer and for QA's
  `emil-prep-for-prod` pass. They are his and are not included here; install
  your own copy. Without them the other three personas still work, and
  `scripts/check.sh` reports each missing skill by name.

## Install

```sh
git clone https://github.com/NickolasBenakis/agent-team.git && cd agent-team
./install.sh             # symlinks skills/ and vendor/ into ~/.claude/skills and ~/.agents/skills
./scripts/check.sh --installed

# optional: @-tag autocomplete in the orchestrator thread
(cd plugin && npm install && bb plugin install . --yes)
```

## Use

In any bb thread: **`/team-up`**, or ask for it ("spawn the team for
my-app"). The skill dry-runs, then creates:

- a section (default `👥 Team <date>`)
- `🎯 Orchestrator`, plus `🧭 PM`, `🎨 Design`, `🛠️ Fullstack` and `🧪 QA` as its children
- own worktrees for Design and Fullstack when the project has a git remote

Then talk to the orchestrator. You can also open any persona thread and talk
to it directly, e.g. let the PM grill you.

Script directly:

```sh
skills/team-up/scripts/team-up.sh --project <id> --name "👥 Stegastiko" [--isolation worktree|shared] [--base-branch main] [--dry-run]
TEAM_MODEL_QA=claude-sonnet-5-5 skills/team-up/scripts/team-up.sh ...
```

## How the team talks

- The orchestrator briefs a persona with `bb thread tell --mode auto`.
- A persona's final answer goes back to the orchestrator automatically
  (parent thread), starting with `STATUS: DONE | BLOCKED | NEEDS-HUMAN | NEEDS-<ROLE>`.
- Personas never message each other; the orchestrator routes.
- You can tag teammates in the orchestrator thread: `@pm`, `@design`,
  `@fullstack`, `@qa`, `@all`. The orchestrator briefs whoever you tagged.
  With the plugin in `plugin/` they autocomplete as you type (`@d` → design).
- The orchestrator keeps `.team/roster.md` and `.team/board.md`; each persona
  keeps its specs, tickets and QA sessions in `.team/` in its own workspace,
  passed around by absolute path.
- Merges, deploys, spending and anything outward go to you as one batched
  `🙋 Needs you:` message.

## Layout

```
skills/   team-orchestrator, team-pm, team-design-engineer, team-fullstack, team-qa, break-it, team-up
vendor/   third-party skills, pinned (see vendor/SOURCES.md)
plugin/   bb plugin: @-tag autocomplete + `bb agent-team register|show|list|forget`
scripts/  check.sh: the finish-line check
```

## License

MIT for everything outside `vendor/` (see `LICENSE`). Each vendored skill keeps
its own license, listed in `vendor/SOURCES.md`. Two of them
(`discovery-process`, `discovery-interview-prep`) are CC BY-NC-SA 4.0:
non-commercial use only.
