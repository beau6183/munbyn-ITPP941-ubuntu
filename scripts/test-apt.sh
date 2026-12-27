#!/bin/bash
# Exercise the same index and signature code using an ephemeral test identity.
set -euo pipefail
work=$(mktemp -d)
export GNUPGHOME="$work/key"
trap 'gpgconf --kill gpg-agent; rm -rf "$work"' EXIT
mkdir -m 700 "$GNUPGHOME"
mkdir -p "$work/lists/partial" "$work/archives/partial"
unset APT_KEY_PASSPHRASE
gpg --batch --passphrase '' --quick-generate-key 'CI test only <ci@example.invalid>' ed25519 sign 1d
key=$(gpg --batch --with-colons --list-secret-keys | awk -F: '$1=="fpr"{print $10;exit}')
./scripts/build-apt.sh "$1" "$work/repo" "$key"
echo "deb [signed-by=$work/repo/munbyn.gpg] file:$work/repo ./" > "$work/test.list"
opts=(-o Dir::Etc::sourcelist="$work/test.list" -o Dir::Etc::sourceparts=-
      -o Dir::State::lists="$work/lists" -o Dir::Cache="$work" -o Dir::State::status=/dev/null
      -o APT::Update::Error-Mode=any)
apt-get "${opts[@]}" update
(cd "$work" && apt-get "${opts[@]}" download munbyn-itpp941)
cmp "$1" "$work"/*.deb
