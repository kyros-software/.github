#!/usr/bin/env bash
# Creates or updates the labels of labels.json in a repository. GitHub does not inherit labels from
# the .github repository, and the issue forms set "bug", "feature" and "needs-triage": every repo that
# uses them needs these labels. Existing labels that are not in the list are left alone.
#
#   scripts/sync-labels.sh kyros-software/tandem
#   scripts/sync-labels.sh --dry-run kyros-software/tandem
#
# Needs: gh (authenticated) and jq.
set -euo pipefail

dry=0
if [ "${1:-}" = "--dry-run" ]; then dry=1; shift; fi
repo="${1:?usage: sync-labels.sh [--dry-run] owner/repo}"
labels="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)/labels.json"

for tool in gh jq; do
  command -v "$tool" >/dev/null || { echo "sync-labels: missing $tool" >&2; exit 2; }
done

n=$(jq length "$labels")
for i in $(seq 0 $((n - 1))); do
  name=$(jq -r ".[$i].name" "$labels")
  color=$(jq -r ".[$i].color" "$labels")
  desc=$(jq -r ".[$i].description" "$labels")
  if [ "$dry" = 1 ]; then
    echo "would set: $name ($color) $desc"
  else
    gh label create "$name" --repo "$repo" --color "$color" --description "$desc" --force >/dev/null
    echo "set: $name"
  fi
done
