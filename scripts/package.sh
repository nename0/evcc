#!/usr/bin/env bash
set -euo pipefail

source scripts/version.sh
mkdir -p artifacts
export BINARY="artifacts/$ASSET"
install -m 755 source/evcc "$BINARY"
envsubst < packaging/nfpm.yaml > artifacts/nfpm.yaml
nfpm package --config artifacts/nfpm.yaml --packager deb --target "artifacts/$PACKAGE"
[[ $(dpkg-deb -f "artifacts/$PACKAGE" Version) == "$VERSION-$REVISION" ]]
[[ $(dpkg-deb -f "artifacts/$PACKAGE" Architecture) == "$ARCH" ]]
