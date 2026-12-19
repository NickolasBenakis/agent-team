# Decisions

- **Skill + script, not a bb plugin.** `team-up` is a skill wrapping a bash
  script around the bb CLI. A plugin (`bb team up`, sidebar button) is the
  heavier option; worth it only if you want UI. Crew (community plugin) is
  the off-the-shelf alternative.
- **Personas are long-lived threads; roles live in skills.** The thread can
  be compacted or restarted and the role comes back from its skill.
- **Orchestrator is spawned last** with the roster in its prompt, then the
  four personas are re-parented to it. That avoids a "wait for roster" turn.
- **Isolation:** Design and Fullstack get their own worktree when the project
  has a git remote (`--isolation auto`); PM, QA and the orchestrator use the
  project's default environment. QA tests branches by the path in its brief.
  Projects with a local-only git repo need `--isolation worktree` explicitly.
- **Models/permissions follow your bb defaults.** Per-role override via
  `TEAM_MODEL_<ROLE>`; no model is hardcoded.
- **Team state in `.team/`** in the orchestrator's workspace, with absolute
  paths in every brief, because personas may sit in other worktrees.
- **Limits in the orchestrator:** at most 2 personas building at once, at most
  3 QA ↔ fix rounds before escalating, never spawns threads.
- **Vendored, not live-linked**, third-party skills: pinned commits, reviewed
  once, so an upstream change can't silently change agent behavior.
- **Picked one skill per job:** Matt's `tdd` over Addy's; `webapp-testing`
  over `lackeyjb/playwright-skill` (that one needs an npm install inside the
  skill dir and pre-approves `npm`/`node` via `allowed-tools`). Skipped Matt's
  `triage` and `code-review`: they collide with your `triage` and the
  built-in `/code-review`.
- **`to-spec` / `to-tickets` can't be model-invoked**
  (`disable-model-invocation`), so the PM skill reads and follows their files,
  with a local-markdown tracker in `.team/` instead of `/setup-matt-pocock-skills`.
- **deanpeters discovery skills are CC BY-NC-SA** (non-commercial). Fine for
  personal projects; swap for `absolutelyskilled/product-discovery` (MIT)
  if a project turns commercial.
- **Skills are global.** bb/Claude Code have no per-thread skill scoping, so
  every persona can see every skill; the persona skill says which to use.
- **Each persona writes artifacts to `.team/` in its own workspace** and
  reports absolute paths. bb thread sandboxes only allow writes inside the
  thread's own workspace, so a shared `.team/` across worktrees can't work.
- **The roster lives in `.team/roster.md`**, written by the orchestrator at
  startup. Thread titles aren't reliable: personas retitle as they work.
- **Only `STATUS:` lines move work.** Every persona turn reaches the
  orchestrator (it's the parent), including your direct chats with a persona
  and the startup "ready" replies; the orchestrator ignores those for routing.
- **Pushing feature branches and opening draft PRs is allowed** without
  asking (it's what `factory` does); merges, default-branch pushes, deploys,
  spending and messages to real people/services go to you.
- **QA never edits a checkout.** Proposed regression tests go to
  `.team/qa/tests/` and the owner adds them on their branch.
- **Shared isolation = one builder at a time**, commit or stash before
  reporting. In the Personal project every thread already gets its own
  workspace, so "shared" there only means "no git worktrees".
- **The dry run reads the project (read-only)**, so it shows exactly the
  isolation the real run will use and rejects unknown projects.
- **@-tags are routed by the orchestrator, never delivered directly.** bb
  has no native mention delivery; the plugin only adds autocomplete and a
  hidden note naming the persona's thread. Direct delivery would bypass the
  board and the builder limits.
- **Autocomplete only in the registered orchestrator thread.** The plugin's
  roster is keyed by the orchestrator thread id, so `@design` never pops up in
  unrelated threads, and search needs no bb API calls (it has a 2s budget).
  `team-up.sh` registers the roster; a failed registration only prints a retry
  command and never undoes the team.
- **bb only asks plugins for suggestions after one typed letter** (`@d`, not
  bare `@`); that's the server's rule, not ours.
- **Matching is tag prefix, then word prefix** in the description: `@d` →
  design only (not "Product"), `@eng` → the three engineers.
- **The plugin is installed from this repo by path** and is not part of
  `install.sh`: plugins are full-trust server code, so installing one stays an
  explicit step. Archived teams leave a small kv row; `bb agent-team forget`
  removes it.
- **`.team/roster.md` beats the plugin's roster** if they ever disagree; the
  orchestrator says so and points at `bb agent-team register`.
- **check.sh skips the plugin's unit tests when `plugin/node_modules` is
  missing** (prints a note) so a fresh clone can still run the skill checks;
  run `npm install` in `plugin/` to cover it.
- **The Fullstack Engineer gets a second-model review before reporting**
  (step 5 of its skill, added 2026-12-19). In two benchmark runs against the
  100x skill, an Opus reviewer of Fable-built code found a real bug each time
  (run 2: lost writes on overlapping requests), while same-model self-review
  did not. Capped at two rounds because each round cost about 15 minutes in
  that benchmark. It runs through the Agent tool on the subscription, never
  an API key. We did not adopt the rest of 100x: same test results at about
  5x the time.
- **The PM grills the human before every new-feature spec** (step 4 of its
  skill, added 2026-12-19). Before, grilling was the PM's call, so a brief
  that looked clear went straight to a spec. Now one round is the default and
  more rounds run only when answers open decisions that change the spec, to
  limit the human's time. Skipped for bug fixes, small changes, and on "no
  grilling".
