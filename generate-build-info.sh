#!/bin/bash

set -eu

COMMIT_ID=$(git rev-parse HEAD)

BRANCH="${GIT_BRANCH:-}"
BRANCH="${BRANCH#refs/remotes/origin/}"
BRANCH="${BRANCH#origin/}"

if [ -z "$BRANCH" ] || [ "$BRANCH" = "HEAD" ]; then
    BRANCH=$(git branch -r --contains "$COMMIT_ID" \
        | sed -nE 's/^[[:space:]]*origin\/([^[:space:]]+)[[:space:]]*$/\1/p' \
        | head -n 1)
fi

if [ -z "$BRANCH" ] || [ "$BRANCH" = "HEAD" ]; then
    echo "ERROR: Unable to determine Git branch"
    exit 1
fi

printf '{ "version":"%s", "branch":"%s", "name":"flask-app-example"}\n' \
    "$COMMIT_ID" "$BRANCH" > build-info.json

echo "Wrote build-info.json"
echo "Branch: $BRANCH"
echo "Commit: $COMMIT_ID"