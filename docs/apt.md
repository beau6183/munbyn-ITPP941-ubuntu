# Signed APT updates

The optional feed is live. [Subscribe on Ubuntu](#subscribe-on-ubuntu). Each deployment replaces the
index and serves a single approved release. Publishing a prerelease makes it
available to every subscriber. Use a newer stable release for routine updates.

## One-time GitHub configuration

1. In repository **Settings → Pages**, select **GitHub Actions** as the source.
   This workflow owns the repository's Pages site. Do not use it alongside
   another site at the same URL.
2. In **Settings → Environments** create an environment named `apt`.
   Allow deployments from the branch `main` only. Protect main and require
   a trusted reviewer for signing. Review workflow changes before approval.
3. On a trusted machine with GnuPG, generate a dedicated key with a strong
   passphrase. Do not reuse a personal identity. Protect the backup and
   revocation certificate offline and plan renewal before expiration.

```sh
gpg --quick-generate-key 'Munbyn ITPP941 APT signing' ed25519 sign 2y
gpg --list-secret-keys --fingerprint 'Munbyn ITPP941 APT signing'
```

4. Record the full primary fingerprint (uppercase, no spaces) in the
   **environment variable** `APT_KEY_FINGERPRINT`. Add two **environment
   secrets**, `APT_KEY_PASSPHRASE` and `APT_SIGNING_KEY`. The latter holds
   the entire ASCII-armored private key. With an authenticated GitHub CLI
   you can pipe it directly into the secret without displaying it.

```sh
# Replace the example with your public fingerprint.
fingerprint=YOUR_FULL_FINGERPRINT
gpg --armor --export-secret-keys "$fingerprint" | gh secret set APT_SIGNING_KEY --env apt
gh secret set APT_KEY_PASSPHRASE --env apt
gh variable set APT_KEY_FINGERPRINT --env apt --body "$fingerprint"
```

Never send the key or passphrase in chat, commit them, or place them on
Pages. Publish only the fingerprint through a separate trusted channel.

## Publish

Run **Actions → Publish signed APT repository → Run workflow** on main.
Enter an existing release tag (alpha 2 or later). The workflow checks
the version, checksum, GitHub provenance and tagged commit before signing.
It verifies both signatures and deploys the public files via GitHub Pages.
Use the deployed site URL reported by the workflow.

## Subscribe on Ubuntu

The feed includes experimental packages. Check the fingerprint below
against a trusted copy before installing the signing key. Run the block
on Ubuntu. It scopes trust to this feed. APT then offers newer packages on
normal system updates. This does not enable unattended installation.

```sh
(
set -eu
url=https://beau6183.github.io/munbyn-ITPP941-ubuntu
expected=D2815B11A5225B2F2F3F7E9D780EFF6BA2CDD537
tmp=$(mktemp)
trap 'rm -f "$tmp"' EXIT
curl -fsSL "$url/munbyn.gpg" -o "$tmp"
actual=$(gpg --show-keys --with-colons "$tmp" | awk -F: '$1=="pub"{p=1} p && $1=="fpr"{print $10;p=0}')
test "$actual" = "$expected" || { echo 'Unexpected signing key'; exit 1; }
sudo install -Dm644 "$tmp" /etc/apt/keyrings/munbyn.gpg
echo "deb [signed-by=/etc/apt/keyrings/munbyn.gpg] $url/ ./" |
  sudo tee /etc/apt/sources.list.d/munbyn.list
sudo apt update
sudo apt install munbyn-itpp941
)
```

To unsubscribe, remove only `/etc/apt/sources.list.d/munbyn.list` and
`/etc/apt/keyrings/munbyn.gpg`, then run `sudo apt update`.
