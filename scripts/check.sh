#!/usr/bin/env bash
# Finish-line check for agent-team. Prints every problem, exits 1 if any.
#   1. every skill dir has a SKILL.md whose name matches the dir
#   2. every skill a persona names is available, and each persona still names
#      the skills its role depends on
#   3. scripts parse; team-up.sh --dry-run issues the expected commands for
#      worktree, shared and auto isolation, and rejects bad input
#   4. the plugin's unit tests and typecheck pass (when its deps are installed)
#   5. (with --installed) every repo skill is linked into ~/.claude/skills
# Part 3 needs a running bb (dry runs read projects, read-only).
set -uo pipefail

repo="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
team_up="$repo/skills/team-up/scripts/team-up.sh"
BB="${BB_CLI:-bb}"
fail=0
err() { echo "FAIL: $*"; fail=1; }

# 1. frontmatter
for f in "$repo"/skills/*/SKILL.md "$repo"/vendor/*/SKILL.md; do
  dir="$(basename "$(dirname "$f")")"
  name="$(sed -n '2,10s/^name: *//p' "$f" | head -1 | tr -d '"')"
  desc="$(sed -n '2,10s/^description: *//p' "$f" | head -1)"
  [[ "$(head -1 "$f")" == "---" ]] || err "$f: no frontmatter"
  [[ "$name" == "$dir" ]] || err "$f: name '$name' != dir '$dir'"
  [[ -n "$desc" ]] || err "$f: empty description"
done

# 2a. referenced skills exist. Persona skills name skills in `backticks` in
#     their tables. Claude Code's bundled skills have no files on disk, so
#     they are listed here by name.
builtin="code-review simplify security-review run"
available=" $builtin "
for d in "$repo"/skills/*/ "$repo"/vendor/*/ "$HOME"/.claude/skills/*/; do
  available+="$(basename "$d") "
done
for f in "$repo"/skills/team-*/SKILL.md; do
  for ref in $(grep -E '^\|' "$f" | grep -oE '`[a-z0-9]+(-[a-z0-9]+)*`' | tr -d '`' | sort -u); do
    case "$ref" in team-*|clerk) continue ;; esac
    [[ "$available" == *" $ref "* ]] || err "$(basename "$(dirname "$f")") references missing skill '$ref'"
  done
done
for ref in to-spec to-tickets; do
  [[ -f "$repo/vendor/$ref/SKILL.md" ]] || err "team-pm follows vendor/$ref/SKILL.md but it is missing"
done

# 2b. each persona still names the skills its role depends on
require() {
  local persona="$1"; shift
  local f="$repo/skills/$persona/SKILL.md"
  for s in "$@"; do grep -q "\`$s\`\|/$s/" "$f" || err "$persona no longer names '$s'"; done
}
require team-pm idea-refine grilling discovery-process discovery-interview-prep research to-spec to-tickets
require team-design-engineer emil-design-foundations emil-ui-polish emil-ui-review emil-marketing-pages emil-unslop-design
require team-fullstack factory oneshot codebase-design api-and-interface-design tdd source-driven-development observability-and-instrumentation
for tag in @pm @design @fullstack @qa @all roster.md; do
  grep -q -- "$tag" "$repo/skills/team-orchestrator/SKILL.md" || err "team-orchestrator no longer documents tag '$tag'"
done
require team-qa webapp-testing exploratory-testing break-it security-testing diagnosing-bugs emil-prep-for-prod

# 3. scripts
for s in "$repo"/install.sh "$repo"/scripts/*.sh "$team_up"; do
  bash -n "$s" || err "$s: syntax error"
done

count() { grep -c -- "$2" <<<"$1" || true; }
dry() { # dry <label> <args...>: run a dry run, fail the check if it exits non-zero
  local label="$1"; shift
  local out
  if ! out="$(bash "$team_up" "$@" --dry-run 2>&1)"; then err "dry-run ($label) failed: $out"; fi
  printf '%s' "$out"
}
expect_team() { # expect_team <label> <output> <worktrees>
  local label="$1" out="$2" wt="$3"
  [[ "$(count "$out" 'thread section create')" == 1 ]] || err "$label: expected 1 section create"
  [[ "$(count "$out" 'thread spawn')" == 5 ]] || err "$label: expected 5 spawns, got $(count "$out" 'thread spawn')"
  [[ "$(count "$out" 'thread update')" == 4 ]] || err "$label: expected 4 parent updates"
  [[ "$(count "$out" 'new-environment worktree')" == "$wt" ]] || err "$label: expected $wt worktrees"
  for skill in team-orchestrator team-pm team-design-engineer team-fullstack team-qa; do
    grep -q "$skill" <<<"$out" || err "$label: no thread loads $skill"
  done
  grep -q 'Dry run: nothing was created' <<<"$out" || err "$label: dry run not labelled as such"
  if (( plugin_live )); then
    [[ "$(count "$out" 'agent-team register')" == 1 ]] || err "$label: roster not registered with the Agent Team plugin"
  else
    grep -q 'install the Agent Team plugin' <<<"$out" || err "$label: no hint to install the Agent Team plugin"
  fi
}
plugin_live=0
"$BB" agent-team --help >/dev/null 2>&1 && plugin_live=1

if ! "$BB" project show proj_personal --json >/dev/null 2>&1; then
  err "bb is not reachable; can't run the team-up dry runs"
else
  expect_team "worktree" "$(dry worktree --project proj_personal --isolation worktree --base-branch main)" 2
  out="$(dry shared --project proj_personal --isolation shared)"
  expect_team "shared" "$out" 0
  grep -q 'share a checkout' <<<"$out" || err "shared: builders aren't told they share a checkout"
  # auto must resolve from the project's git remote, the same as a real run
  expect_team "auto/no-remote" "$(dry auto-personal --project proj_personal)" 0
  remote_project="$("$BB" project list --json 2>/dev/null | python3 -I -c 'import json,sys
print(next((p["id"] for p in json.load(sys.stdin) if p.get("gitRemoteUrl")), ""))')"
  if [[ -n "$remote_project" ]]; then
    expect_team "auto/remote" "$(dry auto-remote --project "$remote_project")" 2
  else
    echo "note: no project with a git remote; skipped the auto/remote dry run"
  fi
  # bad input is rejected
  BB_PROJECT_ID= bash "$team_up" --dry-run >/dev/null 2>&1 && err "team-up ran without a project"
  bash "$team_up" --project proj_does_not_exist --dry-run >/dev/null 2>&1 && err "team-up accepted an unknown project"
  bash "$team_up" --project proj_personal --isolation nope --dry-run >/dev/null 2>&1 && err "team-up accepted --isolation nope"
  bash "$team_up" --project proj_personal --base-branch main --dry-run >/dev/null 2>&1 \
    && err "team-up silently dropped --base-branch on a shared (no-remote) project"
fi

# 4. plugin
if [[ -d "$repo/plugin/node_modules" ]]; then
  (cd "$repo/plugin" && npm test --silent >/dev/null 2>&1) || err "plugin: unit tests fail (cd plugin && npm test)"
  (cd "$repo/plugin" && npx --no-install tsc -p . >/dev/null 2>&1) || err "plugin: typecheck fails (cd plugin && npm run typecheck)"
else
  echo "note: plugin/node_modules missing; skipped plugin tests (cd plugin && npm install)"
fi

# 5. installed links
if [[ "${1:-}" == "--installed" ]]; then
  for d in "$repo"/skills/*/ "$repo"/vendor/*/; do
    n="$(basename "$d")"
    for root in "$HOME/.claude/skills" "$HOME/.agents/skills"; do
      t="$root/$n"
      [[ -L "$t" && "$(readlink "$t")" == "$repo"/* ]] || err "$n is not linked into $root"
    done
  done
fi

if (( fail )); then echo "check: FAILED"; exit 1; fi
echo "check: OK ($(ls -d "$repo"/skills/*/ "$repo"/vendor/*/ | wc -l | tr -d ' ') skills)"
