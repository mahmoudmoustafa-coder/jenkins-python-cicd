#!/bin/bash

set -eu

BRANCH="${GIT_BRANCH:-$(git rev-parse --abbrev-ref HEAD)}"
BRANCH="${BRANCH#origin/}"

COMMIT_ID=$(git rev-parse HEAD)

echo "{ \"version\":\"${COMMIT_ID}\", \"branch\":\"${BRANCH}\", \"name\":\"flask-app-example\"}" > build-info.json

echo "Wrote build-info.json"
echo "Branch: ${BRANCH}"
echo "Commit: ${COMMIT_ID}"