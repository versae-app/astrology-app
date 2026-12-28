#!/usr/bin/env bash
# CI only: post (or update) a "dev build ready" comment on the branch's open pull request.
# Keeps a single comment per PR instead of adding a new one on every push.
set -euo pipefail

MARKER="<!-- versae-dev-build -->"
PR="$(gh pr list --repo "$GITHUB_REPOSITORY" --head "$BRANCH_NAME" --state open \
    --json number --jq '.[0].number // empty')"
if [[ -z "$PR" ]]; then
    echo "No open pull request for $BRANCH_NAME; skipping comment."
    exit 0
fi

BODY="$MARKER
### 📱 Dev build ready

Tests passed on \`${COMMIT:0:7}\` · [CI run]($RUN_URL)

Open this build in the iPhone Simulator:
\`\`\`
scripts/try-build.sh $PR
\`\`\`"

EXISTING="$(gh api "repos/$GITHUB_REPOSITORY/issues/$PR/comments" --paginate \
    --jq ".[] | select(.body | startswith(\"$MARKER\")) | .id")"
EXISTING="${EXISTING%%$'\n'*}"
if [[ -n "$EXISTING" ]]; then
    gh api -X PATCH "repos/$GITHUB_REPOSITORY/issues/comments/$EXISTING" -f body="$BODY" >/dev/null
    echo "Updated dev build comment on PR #$PR"
else
    gh pr comment "$PR" --repo "$GITHUB_REPOSITORY" --body "$BODY" >/dev/null
    echo "Posted dev build comment on PR #$PR"
fi
