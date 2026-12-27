#!/usr/bin/env bash
set -euo pipefail

live=$(curl -fsSL --retry 2 "https://nename0.github.io/evcc/$SITE/version" || true)
source scripts/version.sh
version=$VERSION-$REVISION
if [[ $live =~ ^[0-9]+\.[0-9]+\.[0-9]+-[0-9]+$ ]] && dpkg --compare-versions "$live" ge "$version" &&
    gh release view "$TAG" --json assets --jq '.assets[].name' | grep -Fxq "$ASSET"; then
    echo "$TAG is published"
else
    gh workflow run my-release.yml --ref my-deployment-schedule -f tag="$TAG"
fi
