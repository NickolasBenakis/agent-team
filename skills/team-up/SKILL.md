---
name: team-up
description: Spawn a product team in bb - a new sidebar section with an Orchestrator thread and four persona threads (PM, Design Engineer, Fullstack Engineer, QA) wired as its children. Use when the human asks to "team up", start or spawn the team, create the agent team, or set up a new team section for a project.
---

# Team Up

Creates one bb section and five threads in it:

| Thread | Skill | Environment |
|---|---|---|
| 🎯 Orchestrator | `team-orchestrator` | project default |
| 🧭 PM | `team-pm` | project default |
| 🎨 Design | `team-design-engineer` | own worktree (git projects) |
| 🛠️ Fullstack | `team-fullstack` | own worktree (git projects) |
| 🧪 QA | `team-qa` | project default |

The four personas become children of the orchestrator, so their reports go
to it automatically.

## Steps

1. **Pick the project.** Use the one the human names; otherwise the current
   thread's project from `bb status`. If that is the Personal project and the
   human mentioned a repo, list projects with `bb project list` and ask which.
2. **Pick the name.** Use the human's name for the team, else
   `👥 <project or feature name>`.
3. **Dry run first**, show the human the plan in two lines, then run it:

   ```sh
   SCRIPT=~/.claude/skills/team-up/scripts/team-up.sh
   bash "$SCRIPT" --project <id> --name "<name>" --dry-run
   bash "$SCRIPT" --project <id> --name "<name>"
   ```

   Options: `--isolation worktree|shared` (default: worktrees when the project
   has a git remote), `--base-branch <ref>`. Override a model with
   `TEAM_MODEL_<ROLE>=<model>` (ORCHESTRATOR, PM, DESIGN, FULLSTACK, QA).

4. **Report** the section and the orchestrator thread as `@thread:<id>` links,
   and tell the human to give work to the orchestrator. Pass on the script's
   last line about @-tags as is: it says either that `@pm`, `@design`,
   `@fullstack`, `@qa` and `@all` autocomplete in the orchestrator thread, or
   how to enable that.

If the script stops partway, it prints what it created; offer to archive
those threads rather than retrying blindly.

This skill is explicit permission to create the section and spawn these five
threads, and nothing more.
