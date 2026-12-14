import assert from "node:assert/strict";
import { test } from "node:test";
import { parseTagId, rosterSchema, suggest, tagContext, type Roster } from "./roster.ts";

const roster: Roster = {
  section: "sec_abc",
  orchestrator: "thr_orch1",
  pm: "thr_pm1",
  design: "thr_des1",
  fullstack: "thr_fs1",
  qa: "thr_qa1",
};

test("empty query suggests every role plus all", () => {
  assert.deepEqual(suggest(roster, "").map((s) => s.title), ["pm", "design", "fullstack", "qa", "all"]);
});

test("prefix narrows: @d → design, @f → fullstack, @q → qa", () => {
  assert.equal(suggest(roster, "d")[0]?.title, "design");
  assert.equal(suggest(roster, "f")[0]?.title, "fullstack");
  assert.equal(suggest(roster, "Q")[0]?.title, "qa");
  assert.equal(suggest(roster, "@pm")[0]?.title, "pm");
  assert.deepEqual(suggest(roster, "d").map((s) => s.title), ["design"]);
  assert.deepEqual(suggest(roster, "a").map((s) => s.title), ["all"]);
});

test("query matches the long role name too", () => {
  assert.deepEqual(suggest(roster, "engineer").map((s) => s.title), ["design", "fullstack", "qa"]);
  assert.deepEqual(suggest(roster, "zzz"), []);
});

test("suggestion ids round-trip through parseTagId", () => {
  for (const s of suggest(roster, "")) {
    const parsed = parseTagId(s.id);
    assert.equal(parsed?.orchestrator, "thr_orch1");
    assert.equal(parsed?.tag, s.title);
  }
  assert.equal(parseTagId("thr_orch1.ceo"), null);
  assert.equal(parseTagId("garbage"), null);
});

test("tag context names the right thread", () => {
  const one = tagContext(roster, "design");
  assert.match(one, /thread thr_des1/);
  assert.doesNotMatch(one, /thr_qa1/);
  const all = tagContext(roster, "all");
  for (const id of ["thr_pm1", "thr_des1", "thr_fs1", "thr_qa1"]) assert.match(all, new RegExp(id));
  assert.match(tagContext(null, "qa"), /roster\.md/);
});

test("roster validation rejects bad ids", () => {
  assert.equal(rosterSchema.safeParse({ ...roster, qa: "dry_id_123" }).success, false);
  assert.equal(rosterSchema.safeParse({ ...roster, qa: "thr_x; rm -rf" }).success, false);
  assert.equal(rosterSchema.safeParse(roster).success, true);
});
