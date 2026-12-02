#!/usr/bin/env bash
set -euo pipefail

key=$( { basename "$PWD"; git branch --show-current; gh pr view --json title --jq .title 2>/dev/null || true; } \
  | grep -oiE '\b[A-Z][A-Z0-9]+-[0-9]+\b' | head -1 | tr '[:lower:]' '[:upper:]' || true)
if [ -n "$key" ]; then
  acli jira workitem view "$key" --web
  exit
fi

id=$(gh pr view --json closingIssuesReferences --jq '.closingIssuesReferences[0].id // empty')
[ -n "$id" ] || { echo "PR names no Jira key and closes no issue"; read -r; exit 1; }
url=$(gh api graphql -f id="$id" -f query='query($id: ID!) { node(id: $id) { ... on Issue { url parent { url } } } }' \
  --jq '.data.node.parent.url // .data.node.url')
"${BROWSER:-xdg-open}" "$url"
