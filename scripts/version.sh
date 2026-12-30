#!/usr/bin/env bash
set -euo pipefail

[[ $TAG =~ ^my-(wd|oe)-([0-9]+\.[0-9]+\.[0-9]+)-([1-9][0-9]*)$ ]] || {
    echo 'Expected my-<wd|oe>-<major.minor.patch>-<revision>' >&2
    exit 1
}
export SITE=${BASH_REMATCH[1]} VERSION=${BASH_REMATCH[2]} REVISION=${BASH_REMATCH[3]}
export ARCH=armhf
case $SITE in
    wd) export ASSET=evcc-linux-armv6 ;;
    oe) export ASSET=evcc-linux-armv7 ;;
esac
export PACKAGE="evcc_${VERSION}-${REVISION}_${ARCH}.deb"
