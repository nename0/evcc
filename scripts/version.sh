#!/usr/bin/env bash
set -euo pipefail

[[ $TAG =~ ^my-(wd|oe)-([0-9]+\.[0-9]+\.[0-9]+)-([1-9][0-9]*)$ ]] || {
    echo 'Expected my-<wd|oe>-<major.minor.patch>-<revision>' >&2
    exit 1
}
export SITE=${BASH_REMATCH[1]} VERSION=${BASH_REMATCH[2]} REVISION=${BASH_REMATCH[3]}
case $SITE in
    wd) export ARCH=armhf ASSET=evcc-linux-armv6 ;;
    oe) export ARCH=arm64 ASSET=evcc-linux-arm64 ;;
esac
export PACKAGE="evcc_${VERSION}-${REVISION}_${ARCH}.deb"
