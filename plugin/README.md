# bb-plugin-agent-team

@-tag autocomplete for teams created by `team-up` (see the repo README).

In a team's orchestrator thread, type `@` plus a letter: the message box
suggests `@pm`, `@design`, `@fullstack`, `@qa` and `@all`. A picked tag adds a
hidden note naming that persona's thread, and the orchestrator briefs it
(`team-orchestrator` skill, "Tags"). The plugin never messages a persona.

```sh
npm install
npm test && npm run typecheck
bb plugin install . --yes      # bb plugin reload agent-team after edits
```

`team-up.sh` registers each new team. By hand: see
`skills/agent-team-cli/SKILL.md` (`bb agent-team register|show|list|forget`).

Files: `roster.ts` (matching and note text, unit-tested in `roster.test.ts`),
`server.ts` (mention provider + CLI, rosters in plugin kv storage).
