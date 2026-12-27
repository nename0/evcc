#!/usr/bin/env bash
set -euo pipefail

source scripts/version.sh
if gh release view "$TAG" --json assets --jq '.assets[].name' > existing-assets; then
    if ! grep -Fxq "$ASSET" existing-assets; then
        gh release upload "$TAG" "artifacts/$ASSET"
    fi
else
    gh release create "$TAG" "artifacts/$ASSET" --verify-tag --latest=false \
        --title "$TAG" --notes "Linux $ARCH for $SITE, based on evcc $VERSION, revision $REVISION. Commit $COMMIT."
fi
