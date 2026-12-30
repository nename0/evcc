#!/usr/bin/env bash
set -euo pipefail

root=$(cd "$(dirname "$0")/.." && pwd)
tmp=$(mktemp -d)
trap 'gpgconf --kill gpg-agent; rm -rf "$tmp"' EXIT
cd "$tmp"
git init -q --bare origin
git init -q work
cd work
git remote add origin "$tmp/origin"
ln -s "$root/scripts" "$root/packaging" .
mkdir source keys
cp /bin/true source/evcc
chmod 700 keys
export GNUPGHOME=$PWD/keys APT_PASSPHRASE=disposable
gpg --batch --pinentry-mode loopback --passphrase "$APT_PASSPHRASE" \
    --quick-generate-key 'Disposable test key' rsa2048 sign 1d
export APT_SIGNING_KEY TAG
APT_SIGNING_KEY=$(gpg --batch --pinentry-mode loopback --passphrase "$APT_PASSPHRASE" --armor --export-secret-keys)
for TAG in my-wd-0.9.1-1 my-oe-0.9.1-1 my-wd-0.9.1-2 my-wd-0.9.1-3 my-wd-0.9.1-10 my-wd-0.9.1-4; do
    scripts/snapshot.sh restore
    if [[ $TAG == my-oe-0.9.1-1 ]]; then
        mkdir -p pages/oe/{pool/main,dists/stable/main/binary-amd64}
        touch pages/oe/pool/main/evcc_0.9.0-1_amd64.deb
        touch pages/oe/dists/stable/main/binary-amd64/Packages{,.gz}
    fi
    scripts/package.sh
    scripts/repository.sh
    scripts/snapshot.sh save
    rm -rf pages
done
scripts/snapshot.sh restore
[[ $(git rev-list --count FETCH_HEAD) == 1 ]]
[[ $(cat pages/wd/version) == 0.9.1-10 && $(cat pages/oe/version) == 0.9.1-1 ]]
[[ $(find pages/wd -name '*.deb' | wc -l) == 3 ]]
[[ -f artifacts/evcc-linux-armv7 && -f artifacts/evcc-linux-armv6 ]]
[[ $(find pages/oe -name '*.deb' | wc -l) == 1 ]]
[[ ! -e pages/oe/dists/stable/main/binary-amd64/Packages ]]
arch=armhf
for site in wd oe; do
    mkdir -p "$site/lists/partial"
    cat > "$site/status" <<EOF
Package: evcc
Status: install ok installed
Priority: optional
Section: utils
Architecture: $arch
Version: 0.9.0-2
Maintainer: Test <test@example.org>
Description: Installed package fixture

EOF
    echo "deb [arch=$arch signed-by=$PWD/pages/evcc-archive-keyring.gpg] file:$PWD/pages/$site stable main" > "$site/local.list"
    opts=(-o Dir::Etc::sourcelist="$PWD/$site/local.list" -o Dir::Etc::sourceparts=-
        -o Dir::State::lists="$PWD/$site/lists" -o Dir::State::status="$PWD/$site/status"
        -o Dir::Cache="$PWD/$site" -o APT::Architecture="$arch" -o Acquire::Languages=none)
    apt-get "${opts[@]}" update
    version=$(cat "pages/$site/version")
    apt-cache "${opts[@]}" policy evcc | grep -F "Candidate: $version"
    apt-get "${opts[@]}" -s upgrade | grep -F "Inst evcc [0.9.0-2] ($version "
done
echo "APT tests passed"
