#!/usr/bin/env bash
# Spawn a product team into a new bb sidebar section:
#   🎯 Orchestrator  (parent of the four personas)
#   🧭 PM · 🎨 Design · 🛠️ Fullstack · 🧪 QA
#
# Usage:
#   team-up.sh [--project <id>] [--name <section name>]
#              [--isolation auto|worktree|shared] [--base-branch <ref>]
#              [--dry-run]
#
#   --project      bb project id (default: $BB_PROJECT_ID)
#   --name         section name (default: "👥 Team <yyyy-mm-dd>")
#   --isolation    worktree: Design and Fullstack each get their own managed
#                  worktree. shared: everyone uses the project's default
#                  environment. auto (default): worktree when the project has
#                  a git remote, shared otherwise.
#   --base-branch  base ref for the worktrees (worktree isolation only)
#   --dry-run      print the bb commands instead of running them
#
# Model, provider and permission mode follow your bb defaults; set
# TEAM_MODEL_<ROLE> (ORCHESTRATOR, PM, DESIGN, FULLSTACK, QA) to override one,
# e.g. TEAM_MODEL_QA=claude-sonnet-5-5.
set -euo pipefail

BB="${BB_CLI:-bb}"
project="${BB_PROJECT_ID:-}"
name="👥 Team $(date +%Y-%m-%d)"
isolation="auto"
base_branch=""
dry_run=0

die() { echo "team-up: $*" >&2; exit 1; }

while [[ $# -gt 0 ]]; do
  case "$1" in
    --project) [[ $# -ge 2 ]] || die "--project needs a value"; project="$2"; shift 2 ;;
    --name) [[ $# -ge 2 ]] || die "--name needs a value"; name="$2"; shift 2 ;;
    --isolation) [[ $# -ge 2 ]] || die "--isolation needs a value"; isolation="$2"; shift 2 ;;
    --base-branch) [[ $# -ge 2 ]] || die "--base-branch needs a value"; base_branch="$2"; shift 2 ;;
    --dry-run) dry_run=1; shift ;;
    -h|--help) sed -n '2,25p' "$0"; exit 0 ;;
    *) die "unknown argument: $1 (see --help)" ;;
  esac
done

[[ -n "$project" ]] || die "no project: pass --project <id> or run inside a bb thread"
[[ -n "$name" ]] || die "--name must not be empty"
case "$isolation" in auto|worktree|shared) ;; *) die "--isolation must be auto, worktree or shared" ;; esac

json_field() { python3 -I -c 'import json,sys
d=json.load(sys.stdin)
v=d
for k in sys.argv[1].split("."): v=v.get(k) if isinstance(v,dict) else None
print("" if v is None else v)' "$1"; }

# run_json <field> <bb args...>: run bb with --json, print the field.
run_json() {
  local field="$1"; shift
  if (( dry_run )); then
    printf '[dry-run] %s' "$BB" >&2; printf ' %q' "$@" --json >&2; echo >&2
    echo "dry_${field}_${RANDOM}"
    return
  fi
  local out
  if ! out="$("$BB" "$@" --json)"; then
    echo "team-up: command failed: bb $*" >&2
    echo "$out" >&2
    return 1
  fi
  local value
  value="$(printf '%s' "$out" | json_field "$field")"
  [[ -n "$value" ]] || { echo "team-up: no '$field' in output of bb $1 $2: $out" >&2; return 1; }
  echo "$value"
}

created=()
on_error() {
  if (( ${#created[@]} )); then
    echo "team-up: stopped partway. Created so far (archive or delete them if unwanted):" >&2
    printf '  %s\n' "${created[@]}" >&2
  fi
}
trap on_error ERR

# Read-only, so the dry run does it too: it validates the project and makes
# the dry run resolve isolation exactly like the real run.
project_json="$("$BB" project show "$project" --json 2>/dev/null)" \
  || die "project $project not found (bb project list)"
if [[ "$isolation" == "auto" ]]; then
  remote="$(printf '%s' "$project_json" | json_field gitRemoteUrl)"
  if [[ -n "$remote" ]]; then isolation="worktree"; else isolation="shared"; fi
fi
if [[ -n "$base_branch" && "$isolation" == "shared" ]]; then
  die "--base-branch needs worktree isolation, but isolation is shared (pass --isolation worktree for a local-only git repo)"
fi

section="$(run_json id thread section create "$name")"
created+=("section $section ($name)")

model_for() { local var="TEAM_MODEL_$1"; echo "${!var:-}"; }

# spawn_persona <ROLE> <title> <skill> <isolate:0|1> <intro>
spawn_persona() {
  local role="$1" title="$2" skill="$3" isolate="$4" intro="$5"
  local args=(thread spawn --project "$project" --section "$section" --title "$title")
  if [[ "$isolate" == 1 && "$isolation" == "worktree" ]]; then
    args+=(--new-environment worktree)
    [[ -n "$base_branch" ]] && args+=(--base-branch "$base_branch")
  fi
  local model; model="$(model_for "$role")"
  [[ -n "$model" ]] && args+=(--model "$model")
  local share_note=""
  if [[ "$isolation" == shared && "$isolate" == 1 ]]; then
    share_note="; you share a checkout with the other builder, so commit or stash before every report"
  fi
  local prompt
  prompt="Load the \`$skill\` skill with the Skill tool and follow it for the rest of this thread.

You are the $intro on the product team \"$name\" (bb section $section, isolation: $isolation$share_note).
The team's orchestrator will send you briefs, and the human may also talk to you directly in this thread.
For now, reply with one line confirming your role and the skills you will lean on, then wait for work. Don't start any task yet."
  run_json id "${args[@]}" --prompt "$prompt"
}

pm="$(spawn_persona PM "🧭 PM" team-pm 0 "Product Manager")"; created+=("thread $pm (PM)")
design="$(spawn_persona DESIGN "🎨 Design" team-design-engineer 1 "Design Engineer and Marketer")"; created+=("thread $design (Design)")
fullstack="$(spawn_persona FULLSTACK "🛠️ Fullstack" team-fullstack 1 "Fullstack Engineer")"; created+=("thread $fullstack (Fullstack)")
qa="$(spawn_persona QA "🧪 QA" team-qa 0 "QA Engineer")"; created+=("thread $qa (QA)")

orch_prompt="Load the \`team-orchestrator\` skill with the Skill tool and follow it for the rest of this thread.

You are the orchestrator of the product team \"$name\" (bb section $section, project $project).
Roster:
- PM: $pm
- Design Engineer: $design
- Fullstack Engineer: $fullstack
- QA Engineer: $qa
Isolation: $isolation (Design and Fullstack $( [[ $isolation == worktree ]] && echo "have their own worktrees" || echo "share the project environment")).

Set up .team/ in your workspace now and write this roster, section and isolation to .team/roster.md, then tell the human in a few lines that the team is ready and ask what we're building. Don't brief anyone until the human gives you work."
orch_args=(thread spawn --project "$project" --section "$section" --title "🎯 Orchestrator")
model="$(model_for ORCHESTRATOR)"
if [[ -n "$model" ]]; then orch_args+=(--model "$model"); fi
orch="$(run_json id "${orch_args[@]}" --prompt "$orch_prompt")"
created+=("thread $orch (Orchestrator)")

for t in "$pm" "$design" "$fullstack" "$qa"; do
  run_json id thread update "$t" --parent-thread "$orch" >/dev/null
done

trap - ERR

# @-tag autocomplete (optional): the Agent Team plugin suggests @pm, @design,
# @fullstack, @qa and @all in the orchestrator thread once the roster is
# registered. A failure here never undoes the team.
tags_note="@-tag autocomplete: install the Agent Team plugin (bb plugin install <repo>/plugin), then run bb agent-team register to enable it."
register=(agent-team register --section "$section" --orchestrator "$orch"
  --pm "$pm" --design "$design" --fullstack "$fullstack" --qa "$qa")
if "$BB" agent-team --help >/dev/null 2>&1; then
  if (( dry_run )); then
    printf '[dry-run] %s' "$BB" >&2; printf ' %q' "${register[@]}" >&2; echo >&2
    tags_note="@-tags: type @pm, @design, @fullstack, @qa or @all in the orchestrator thread."
  elif reg_out="$("$BB" "${register[@]}" 2>&1)"; then
    tags_note="@-tags: type @pm, @design, @fullstack, @qa or @all in the orchestrator thread."
  else
    tags_note="@-tag autocomplete: registering the roster failed (${reg_out//$'\n'/ }); retry with: bb ${register[*]}"
  fi
fi
(( dry_run )) && echo "Dry run: nothing was created. The team would look like this:"
cat <<EOF
Team "$name" is up (isolation: $isolation).
  section       $section
  orchestrator  $orch
  PM            $pm
  Design        $design
  Fullstack     $fullstack
  QA            $qa
Talk to the orchestrator to give the team work; open any persona thread to talk to it directly.
$tags_note
EOF
