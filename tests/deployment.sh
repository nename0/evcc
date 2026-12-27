#!/usr/bin/env bash
set -euo pipefail

scripts=$(cd "$(dirname "$0")/../scripts" && pwd)
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
cd "$tmp"
export GIT_CONFIG_GLOBAL=/dev/null GIT_CONFIG_NOSYSTEM=1
export GIT_AUTHOR_NAME=Test GIT_AUTHOR_EMAIL=test@example.org
export GIT_COMMITTER_NAME=Test GIT_COMMITTER_EMAIL=test@example.org
export UPSTREAM=$tmp/upstream GITHUB_OUTPUT=$tmp/output SITE=wd

git init -q -b master upstream
cd upstream
echo original > base
git add base
git commit -qm base
git tag 0.9.0
git switch -qc maintenance
echo patch > fix
git add fix
git commit -qm patch
git tag 0.9.1
git switch -q master
echo feature > feature
git add feature
git commit -qm feature
git tag 0.10.0
git tag 9.0.0-beta

cd ..
git clone -q --bare upstream origin
git clone -q origin work
cd work
git switch -qc my-deployment-wd 0.9.1
echo local > site
git add site
git commit -qm site
git tag 8.0.0
git push -q origin HEAD
export BEFORE COMMIT TAG
prepare() {
    : > "$GITHUB_OUTPUT"
    "$scripts/prepare.sh" wd "$@"
    BEFORE=$(sed -n 's/^before=//p' "$GITHUB_OUTPUT")
    COMMIT=$(sed -n 's/^commit=//p' "$GITHUB_OUTPUT")
    TAG=$(sed -n 's/^tag=//p' "$GITHUB_OUTPUT")
}

prepare
[[ $TAG == my-wd-0.10.0-1 && ! -f fix && -f feature && -f site ]]
git init -q ../publisher
git -C ../publisher remote add origin "$tmp/origin"
(cd ../publisher; "$scripts/push.sh")
git fetch -q origin --tags
[[ $(git rev-parse "$TAG") == "$(git rev-parse origin/my-deployment-wd)" ]]
prepare
grep -qx 'existing=my-wd-0.10.0-1' "$GITHUB_OUTPUT"

git tag my-wd-0.10.0-9
git tag my-wd-0.10.0-10
git commit --amend -qm squash
git push -q --force-with-lease origin HEAD:my-deployment-wd
prepare "$(git rev-parse HEAD)"
[[ $TAG == my-wd-0.10.0-11 && $COMMIT == "$BEFORE" ]]
git commit --allow-empty -qm concurrent
git push -q origin HEAD:my-deployment-wd
if (cd ../publisher; "$scripts/push.sh"); then exit 1; fi
[[ -z $(git ls-remote origin "refs/tags/$TAG") ]]
prepare "$COMMIT"
[[ -z $TAG ]]

echo local > base
git commit -qam local
git push -q origin HEAD:my-deployment-wd
echo conflict > ../upstream/base
git -C ../upstream commit -qam conflict
git -C ../upstream tag 0.11.0
before=$(git rev-parse HEAD)
if "$scripts/prepare.sh" wd; then exit 1; fi
grep -qx base ../conflict.txt
[[ $(git rev-parse HEAD) == "$before" && -z $(git status --porcelain) ]]
echo "Deployment tests passed"
