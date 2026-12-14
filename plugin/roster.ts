// Pure roster logic for the Agent Team plugin: what each tag means, which
// tags match what the human typed, and the context the orchestrator receives.
// No bb APIs here, so it is unit-tested directly (roster.test.ts).
import { z } from "zod";

export const ROLES = [
  { key: "pm", label: "PM", name: "Product Manager", emoji: "🧭", icon: "Compass" },
  { key: "design", label: "Design", name: "Design Engineer", emoji: "🎨", icon: "Palette" },
  { key: "fullstack", label: "Fullstack", name: "Fullstack Engineer", emoji: "🛠️", icon: "Wrench" },
  { key: "qa", label: "QA", name: "QA Engineer", emoji: "🧪", icon: "FlaskConical" },
] as const;

export type RoleKey = (typeof ROLES)[number]["key"];
export type TagKey = RoleKey | "all";

const threadId = z.string().regex(/^thr_[a-z0-9]+$/, "expected a bb thread id like thr_abc123");
const sectionId = z.string().regex(/^[A-Za-z0-9_-]+$/, "expected a bb section id");

export const rosterSchema = z.object({
  section: sectionId,
  orchestrator: threadId,
  pm: threadId,
  design: threadId,
  fullstack: threadId,
  qa: threadId,
});
export type Roster = z.infer<typeof rosterSchema>;

/** kv key for the roster an orchestrator thread runs. */
export const rosterKey = (orchestrator: string) => `orch:${orchestrator}`;

export interface TagSuggestion {
  id: string; // "<orchestrator>.<tag>": resolve() only receives this id
  title: string;
  subtitle: string;
  icon: string;
}

/** Tags matching the typed query, prefix matches first. Empty query = all. */
export function suggest(roster: Roster, query: string): TagSuggestion[] {
  const q = query.trim().toLowerCase().replace(/^@/, "");
  const all: TagSuggestion[] = [
    ...ROLES.map((r) => ({
      id: `${roster.orchestrator}.${r.key}`,
      title: r.key,
      subtitle: `${r.emoji} ${r.name} · ${roster[r.key]}`,
      icon: r.icon,
    })),
    {
      id: `${roster.orchestrator}.all`,
      title: "all",
      subtitle: "👥 Everyone on the team",
      icon: "Users",
    },
  ];
  if (q === "") return all;
  // Match the tag, then the start of any word in its description: "d" finds
  // design (not "Product"), "eng" finds the three engineers.
  const words = (s: TagSuggestion) => `${s.title} ${s.subtitle}`.toLowerCase().split(/[^a-z0-9_]+/);
  const prefix = all.filter((s) => s.title.startsWith(q));
  const rest = all.filter((s) => !s.title.startsWith(q) && words(s).some((w) => w.startsWith(q)));
  return [...prefix, ...rest];
}

/** Splits a suggestion id back into the orchestrator thread and the tag. */
export function parseTagId(id: string): { orchestrator: string; tag: TagKey } | null {
  const m = /^(thr_[a-z0-9]+)\.(pm|design|fullstack|qa|all)$/.exec(id);
  return m ? { orchestrator: m[1]!, tag: m[2] as TagKey } : null;
}

/** Agent-only context attached to the message when the human sends a tag. */
export function tagContext(roster: Roster | null, tag: TagKey): string {
  const head = `[agent-team tag @${tag}]`;
  if (roster === null) {
    return `${head} The human tagged @${tag}, but this team's roster is not registered with the Agent Team plugin. Resolve @${tag} from .team/roster.md and follow the "Tags" section of the team-orchestrator skill.`;
  }
  const targets = tag === "all" ? ROLES : ROLES.filter((r) => r.key === tag);
  const lines = targets.map((r) => `- @${r.key} = ${r.emoji} ${r.name}, thread ${roster[r.key]}`);
  return [
    `${head} The human tagged ${tag === "all" ? "the whole team" : "a teammate"} in this message:`,
    ...lines,
    `Follow the "Tags" section of the team-orchestrator skill: brief ${tag === "all" ? "each of them" : "that thread"} with the part of the message addressed to ${tag === "all" ? "them" : "it"}, in the human's own words.`,
  ].join("\n");
}
