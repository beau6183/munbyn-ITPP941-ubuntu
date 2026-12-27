#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
version=${1:-0.1.0~alpha.1}
[[ $version =~ ^[0-9]+\.[0-9]+\.[0-9]+(~(alpha|beta|rc)\.[0-9]+)?(\+git[0-9]+)?$ ]] || exit 2
root=$(mktemp -d)
trap 'rm -rf "$root"' EXIT
export SOURCE_DATE_EPOCH=${SOURCE_DATE_EPOCH:-$(git log -1 --format=%ct 2>/dev/null || echo 1700000000)}
mkdir -p dist "$root/DEBIAN"
chmod 755 "$root"
DESTDIR="$root" ./install.sh
install -Dm644 LICENSE "$root/usr/share/doc/munbyn-itpp941/copyright"
install -m644 README.md "$root/usr/share/doc/munbyn-itpp941/"
{ echo "Version: $version"; cat debian/control; } > "$root/DEBIAN/control"
filename=$(printf "%s" "$version" | tr "~+" ".-")
dpkg-deb --root-owner-group --build "$root" "dist/munbyn-itpp941_${filename}_all.deb"
