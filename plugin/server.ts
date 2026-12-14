// Agent Team plugin: @-mention suggestions for teams spawned by team-up.
//
// team-up.sh registers each team's roster with `bb agent-team register`. In
// that team's orchestrator thread, typing @ suggests @pm, @design, @fullstack,
// @qa and @all; a sent tag attaches agent-only context naming the persona's
// thread, and the orchestrator briefs it. Tags never message a persona on
// their own: routing stays with the orchestrator so its board stays right.
import { PluginCliError, cliCommand, defineCli, type BbPluginApi } from "@get-bb/plugin-sdk";
import {
  ROLES,
  parseTagId,
  rosterKey,
  rosterSchema,
  suggest,
  tagContext,
  type Roster,
} from "./roster.ts";

export default async function plugin(bb: BbPluginApi) {
  async function readRoster(orchestrator: string): Promise<Roster | null> {
    const parsed = rosterSchema.safeParse(await bb.storage.kv.get(rosterKey(orchestrator)));
    return parsed.success ? parsed.data : null;
  }

  bb.ui.registerMentionProvider({
    id: "team",
    label: "Team",
    async search({ query, threadId }) {
      if (threadId === null) return [];
      const roster = await readRoster(threadId);
      return roster === null ? [] : suggest(roster, query);
    },
    async resolve(itemId) {
      const parsed = parseTagId(itemId);
      // Never throw: a throw blocks the human's send.
      if (parsed === null) return { context: `[agent-team] Unrecognised tag ${itemId}; ignore it.` };
      let roster: Roster | null = null;
      try {
        roster = await readRoster(parsed.orchestrator);
      } catch (error) {
        bb.log.warn(`roster read failed for ${parsed.orchestrator}: ${String(error)}`);
      }
      return { context: tagContext(roster, parsed.tag) };
    },
  });

  const summarize = (r: Roster) =>
    [
      `section       ${r.section}`,
      `orchestrator  ${r.orchestrator}`,
      ...ROLES.map((role) => `${role.key.padEnd(13)} ${r[role.key]}`),
    ].join("\n");

  const threadOption = (description: string) => ({ type: "string", required: true, description }) as const;

  bb.cli.register(
    defineCli({
      name: "agent-team",
      summary: "Register team-up rosters so @pm/@design/@fullstack/@qa/@all autocomplete in the orchestrator thread",
      commands: {
        register: cliCommand({
          summary: "Register (or replace) the roster for one orchestrator thread",
          options: {
            section: threadOption("Team section id"),
            orchestrator: threadOption("Orchestrator thread id"),
            pm: threadOption("Product Manager thread id"),
            design: threadOption("Design Engineer thread id"),
            fullstack: threadOption("Fullstack Engineer thread id"),
            qa: threadOption("QA Engineer thread id"),
            json: { type: "boolean", description: "Print the stored roster as JSON" },
          },
          async run({ options }) {
            const parsed = rosterSchema.safeParse(options);
            if (!parsed.success) {
              throw new PluginCliError(
                parsed.error.issues.map((i) => `--${i.path.join(".")}: ${i.message}`).join("; "),
                { code: "invalid_roster" },
              );
            }
            await bb.storage.kv.set(rosterKey(parsed.data.orchestrator), parsed.data);
            return {
              exitCode: 0,
              stdout: options.json ? JSON.stringify(parsed.data) : `Registered team roster:\n${summarize(parsed.data)}`,
            };
          },
        }),
        show: cliCommand({
          summary: "Show the roster registered for an orchestrator thread",
          positionals: [{ name: "orchestrator", description: "Orchestrator thread id (default: the calling thread)" }],
          options: { json: { type: "boolean", description: "Print JSON" } },
          async run({ positionals, options }, ctx) {
            const id = positionals.orchestrator ?? ctx.threadId;
            if (!id) {
              throw new PluginCliError("no orchestrator thread id", { code: "missing_thread", hint: "bb agent-team show <thr_id>" });
            }
            const roster = await readRoster(id);
            if (roster === null) throw new PluginCliError(`no roster registered for ${id}`, { code: "not_found", exitCode: 3 });
            return { exitCode: 0, stdout: options.json ? JSON.stringify(roster) : summarize(roster) };
          },
        }),
        forget: cliCommand({
          summary: "Remove the roster for an orchestrator thread (after archiving the team)",
          positionals: [{ name: "orchestrator", description: "Orchestrator thread id", required: true }],
          async run({ positionals }) {
            const key = rosterKey(positionals.orchestrator);
            const existed = (await bb.storage.kv.get(key)) != null;
            await bb.storage.kv.delete(key);
            return {
              exitCode: 0,
              stdout: existed ? `Forgot ${positionals.orchestrator}` : `Nothing registered for ${positionals.orchestrator}`,
            };
          },
        }),
        list: cliCommand({
          summary: "List every registered team",
          options: { json: { type: "boolean", description: "Print JSON" } },
          async run({ options }) {
            const keys = await bb.storage.kv.list("orch:");
            const rosters: Roster[] = [];
            for (const key of keys) {
              const parsed = rosterSchema.safeParse(await bb.storage.kv.get(key));
              if (parsed.success) rosters.push(parsed.data);
            }
            if (options.json) return { exitCode: 0, stdout: JSON.stringify(rosters) };
            return {
              exitCode: 0,
              stdout: rosters.length
                ? rosters.map((r) => `${r.orchestrator}  section ${r.section}`).join("\n")
                : "No teams registered.",
            };
          },
        }),
      },
    }),
  );
}
