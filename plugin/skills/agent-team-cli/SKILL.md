---
name: agent-team-cli
description: The `bb agent-team` command from the Agent Team plugin - register, show, list and forget team-up rosters that power @pm/@design/@fullstack/@qa/@all autocomplete in an orchestrator thread. Use when a team's @-tags don't autocomplete, after re-creating a team by hand, or when cleaning up archived teams.
---

# bb agent-team

The Agent Team plugin suggests `@pm`, `@design`, `@fullstack`, `@qa` and
`@all` in the orchestrator thread's message box once that team's roster is
registered. When the human picks a tag, the plugin adds a hidden note to the
message that names the persona's thread, for the orchestrator to route
(see the `team-orchestrator` skill). It never messages a persona itself.

`team-up.sh` registers new teams automatically. The commands are:

```sh
bb agent-team register --section <sec> --orchestrator <thr> \
  --pm <thr> --design <thr> --fullstack <thr> --qa <thr>   # add or replace
bb agent-team show [<orchestrator-thr>]   # default: the calling thread
bb agent-team list
bb agent-team forget <orchestrator-thr>   # after archiving the team
```

Thread ids must look like `thr_abc123`; anything else is rejected.
Suggestions appear in the registered orchestrator thread only, and only once
the human types at least one letter after `@`.
