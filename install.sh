#!/usr/bin/env bash
# Symlink the team skills (skills/) and the vendored third-party skills
# (vendor/) into ~/.claude/skills (Claude Code, and bb threads on it) and
# ~/.agents/skills (Codex and other agents).
#
# Usage: ./install.sh            install / refresh links
#        ./install.sh --uninstall remove only the links this repo created
#
# Never overwrites: a skill name that already exists and isn't ours is
# skipped and reported.
set -euo pipefail

repo="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
roots=("$HOME/.claude/skills" "$HOME/.agents/skills")

ours() { [[ -L "$1" && "$(readlink "$1")" == "$repo"/* ]]; }

skill_dirs() {
  for d in "$repo"/skills/*/ "$repo"/vendor/*/; do
    [[ -f "$d/SKILL.md" ]] && echo "${d%/}"
  done
}

if [[ "${1:-}" == "--uninstall" ]]; then
  for root in "${roots[@]}"; do
    while read -r dir; do
      target="$root/$(basename "$dir")"
      if ours "$target"; then rm "$target"; echo "  removed $target"; fi
    done < <(skill_dirs)
  done
  exit 0
fi

[[ $# -eq 0 ]] || { echo "usage: $0 [--uninstall]" >&2; exit 1; }

skipped=0
for root in "${roots[@]}"; do
  mkdir -p "$root"
  while read -r dir; do
    name="$(basename "$dir")"
    target="$root/$name"
    if ours "$target"; then
      rm "$target"
    elif [[ -e "$target" || -L "$target" ]]; then
      echo "  SKIP $target exists and is not from this repo"
      skipped=$((skipped + 1))
      continue
    fi
    ln -s "$dir" "$target"
    echo "  $target -> $dir"
  done < <(skill_dirs)
done

chmod +x "$repo/skills/team-up/scripts/team-up.sh"
echo "Done. $skipped skipped."
