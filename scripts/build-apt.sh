#!/bin/bash
# Create a flat APT repository in a new directory. Never publish the keyring.
set -euo pipefail
export LC_ALL=C
deb=${1:?path to deb}
output=${2:?new output directory}
fingerprint=${3:?signing fingerprint}
[[ $fingerprint =~ ^[A-F0-9]{40}$ ]]
[[ $(dpkg-deb -f "$deb" Package) == munbyn-itpp941 ]]
[[ $(dpkg-deb -f "$deb" Architecture) == all ]]
mkdir "$output"
cp "$deb" "$output/"
cd "$output"
dpkg-scanpackages . /dev/null > Packages
gzip -n -9c Packages > Packages.gz
{
    echo 'Origin: Munbyn ITPP941 project'
    echo 'Label: Munbyn ITPP941'
    echo "Date: $(date -Ru)"
    echo 'Architectures: amd64 arm64 all'
    echo 'SHA256:'
    for file in Packages Packages.gz; do
        printf ' %s %16s %s\n' "$(sha256sum "$file" | cut -d' ' -f1)" "$(stat -c%s "$file")" "$file"
    done
} > Release
gpg --batch --export "$fingerprint" > munbyn.gpg
sign() {
    gpg --batch --pinentry-mode loopback --passphrase-fd 0 --local-user "$fingerprint" \
        --digest-algo SHA256 "$@" <<< "${APT_KEY_PASSPHRASE:-}"
}
sign --clearsign -o InRelease Release
sign --armor --detach-sign -o Release.gpg Release
gpgv --keyring "$PWD/munbyn.gpg" InRelease
gpgv --keyring "$PWD/munbyn.gpg" Release.gpg Release
touch .nojekyll
