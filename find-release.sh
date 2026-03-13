#!/usr/bin/env bash
set -euo pipefail

usage() {
  echo "Usage: $0 <owner/repo> <pr-number>"
  echo "Example: $0 vllm-project/vllm 34454"
  exit 1
}

if [ $# -ne 2 ]; then
  usage
fi

REPO="$1"
PR="$2"

echo "Looking up merge commit for PR #${PR} in ${REPO}..."

MERGE_SHA=$(gh pr view "$PR" --repo "$REPO" --json mergeCommit,state -q 'if .state != "MERGED" then error("PR is not merged") else .mergeCommit.oid end')

if [ -z "$MERGE_SHA" ]; then
  echo "Error: Could not get merge commit. Is the PR merged?"
  exit 1
fi

echo "Merge commit: ${MERGE_SHA}"
echo ""
echo "Fetching releases and checking which ones contain this commit..."
echo ""

RELEASES=$(gh release list --repo "$REPO" -L 50 --json tagName -q '.[].tagName')

if [ -z "$RELEASES" ]; then
  echo "No releases found in ${REPO}."
  exit 1
fi

CONTAINING_RELEASES=()

for tag in $(echo "$RELEASES" | sort -V); do
  STATUS=$(gh api "repos/${REPO}/compare/${tag}...${MERGE_SHA}" -q '.status' 2>/dev/null || echo "error")
  if [ "$STATUS" = "behind" ] || [ "$STATUS" = "identical" ]; then
    CONTAINING_RELEASES+=("$tag")
  fi
done

if [ ${#CONTAINING_RELEASES[@]} -eq 0 ]; then
  echo "No release found containing PR #${PR}. It may not be in a release yet."
else
  echo "Releases containing PR #${PR}:"
  for r in "${CONTAINING_RELEASES[@]}"; do
    echo "  - $r"
  done
  echo ""
  echo "Earliest release: ${CONTAINING_RELEASES[0]}"
fi
