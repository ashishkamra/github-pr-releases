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

SORTED_RELEASES=$(echo "$RELEASES" | sort -V)
TMPDIR_RESULTS=$(mktemp -d)
trap 'rm -rf "$TMPDIR_RESULTS"' EXIT

check_tag() {
  local tag="$1" repo="$2" sha="$3" outdir="$4"
  STATUS=$(gh api "repos/${repo}/compare/${tag}...${sha}" -q '.status' 2>/dev/null || echo "error")
  if [ "$STATUS" = "behind" ] || [ "$STATUS" = "identical" ]; then
    touch "${outdir}/${tag}"
  fi
}
export -f check_tag

echo "$SORTED_RELEASES" | xargs -P 10 -I {} bash -c 'check_tag "$@"' _ {} "$REPO" "$MERGE_SHA" "$TMPDIR_RESULTS"

CONTAINING_RELEASES=()
while IFS= read -r tag; do
  if [ -f "${TMPDIR_RESULTS}/${tag}" ]; then
    CONTAINING_RELEASES+=("$tag")
  fi
done <<< "$SORTED_RELEASES"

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
