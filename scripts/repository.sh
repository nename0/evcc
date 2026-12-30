#!/usr/bin/env bash
set -euo pipefail

source scripts/version.sh
export GNUPGHOME
GNUPGHOME=$(mktemp -d)
trap 'gpgconf --kill gpg-agent; rm -rf "$GNUPGHOME"' EXIT
: "${APT_SIGNING_KEY:?Set APT_SIGNING_KEY in evcc-apt}"
: "${APT_PASSPHRASE:?Set APT_PASSPHRASE in evcc-apt}"
printf '%s\n' "$APT_SIGNING_KEY" | gpg --batch --import
unset APT_SIGNING_KEY
fingerprint=$(gpg --batch --list-secret-keys --with-colons | awk -F: '$1=="fpr" && !n++ {print $10}')
[[ -n $fingerprint ]]
mkdir -p pages
key=pages/evcc-archive-keyring.gpg
if [[ -f $key ]]; then
    old=$(gpg --batch --show-keys --with-colons "$key" | awk -F: '$1=="fpr" && !n++ {print $10}')
    [[ $fingerprint == "$old" ]] || { echo "Unexpected signing key change" >&2; exit 1; }
fi
gpg --batch --export "$fingerprint" > "$key"

root=pages/$SITE
if [[ -f $root/version ]] && dpkg --compare-versions "$(< "$root/version")" ge "$VERSION-$REVISION"; then
    echo "Preserving the current signed repository"
    exit 0
fi
mkdir -p "$root/pool/main"
cp "artifacts/$PACKAGE" "$root/pool/main/"
cd "$root"
# A site can switch architectures between releases.
for package in pool/main/*.deb; do
    if [[ $package != *_"$ARCH".deb ]]; then rm -- "$package"; fi
done
rm -f dists/stable/main/binary-*/Packages{,.gz}
mapfile -t packages < <(printf '%s\n' pool/main/*.deb | sort -Vr)
if (( ${#packages[@]} > 3 )); then rm -- "${packages[@]:3}"; fi

index=dists/stable/main/binary-$ARCH
mkdir -p "$index"
apt-ftparchive packages pool > "$index/Packages"
gzip -9nc "$index/Packages" > "$index/Packages.gz"
cd dists/stable
rm -f Release Release.gpg InRelease
apt-ftparchive -o APT::FTPArchive::Release::Origin="nename0" \
    -o APT::FTPArchive::Release::Label="evcc-$SITE" \
    -o APT::FTPArchive::Release::Suite=stable \
    -o APT::FTPArchive::Release::Codename=stable \
    -o APT::FTPArchive::Release::Architectures="$ARCH" \
    -o APT::FTPArchive::Release::Components=main release . > ../Release
mv ../Release .
sign() {
    gpg --batch --pinentry-mode loopback --passphrase-fd 3 --local-user "$fingerprint" \
        --digest-algo SHA256 "$@" Release 3<<<"$APT_PASSPHRASE"
}
sign --clearsign --output InRelease
sign --armor --detach-sign --output Release.gpg
gpgv --keyring "$PWD/../../../evcc-archive-keyring.gpg" InRelease
echo "$VERSION-$REVISION" > ../../version
