#!/usr/bin/env bash
set -euo pipefail

tag=${1:?release tag}
[[ $tag =~ ^my-(wd|oe)-[0-9]+\.[0-9]+\.[0-9]+-[1-9][0-9]*$ ]]
case ${BASH_REMATCH[1]} in
    wd) export GOARM=6 ;;
    oe) export GOARM=7 ;;
esac
GOOS=linux GOARCH=arm make build RELEASE=1 TAG_NAME="$tag"
file evcc
go version -m evcc | grep -E "[[:space:]]GOARM=$GOARM$"
