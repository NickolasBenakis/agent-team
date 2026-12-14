# Vendored skills

Copied verbatim (minus each skill's `agents/openai.yaml`) on 2026-11-14 after a
read-through: scripts are benign, and no instructions try to move data,
fetch remote code, or override the user. Re-review before updating.

| Skill | Source repo | Commit | License |
|---|---|---|---|
| grill-me, grilling, research, to-spec, to-tickets, setup-matt-pocock-skills, codebase-design, improve-codebase-architecture, tdd, diagnosing-bugs, handoff | [mattpocock/skills](https://github.com/mattpocock/skills) | 5863806dd4e1 | MIT (`LICENSE.mattpocock`) |
| idea-refine, api-and-interface-design, source-driven-development, observability-and-instrumentation | [addyosmani/agent-skills](https://github.com/addyosmani/agent-skills) | 39b723ceebf8 | MIT (`LICENSE.addyosmani`) |
| webapp-testing | [anthropics/skills](https://github.com/anthropics/skills) | 1780c5e5a552 | Apache-2.0 (`webapp-testing/LICENSE.txt`) |
| exploratory-testing, security-testing | [petrkindlmann/qa-skills](https://github.com/petrkindlmann/qa-skills) | 62434253c259 | MIT (`LICENSE.petrkindlmann`) |
| discovery-process, discovery-interview-prep | [deanpeters/Product-Manager-Skills](https://github.com/deanpeters/Product-Manager-Skills) | 476ae12917b8 | **CC BY-NC-SA 4.0** (`LICENSE.deanpeters`): non-commercial use only |

One local change: the example passwords in
`security-testing/references/auth-tests.md` read `process.env.TEST_USER_PASSWORD`
instead of string literals, so secret scanners don't flag the file.

`webapp-testing` needs Python Playwright (`pip install playwright && playwright install chromium`) the first time QA uses it.
