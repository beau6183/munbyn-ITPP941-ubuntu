#!/bin/bash
# Run on disposable CI runners only.
set -euo pipefail
[[ ${GITHUB_ACTIONS:-} == true ]] || exit 2
export PATH=/usr/sbin:/usr/bin:/bin
sudo apt-get install -y ./dist/*.deb
sudo apt-get install -y xvfb xauth desktop-file-utils
desktop-file-validate /usr/share/applications/munbyn-setup.desktop
xvfb-run -a python3 setup/check.py
./offline.sh
bash test-setup-macos.sh
ppd=/usr/share/ppd/itpp941/itpp941.ppd
cupstestppd "$ppd"
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
ps2pdf sample.ps "$tmp/sample.pdf"
cupsfilter -p "$ppd" -e -m printer/ITPP941 "$tmp/sample.pdf" > "$tmp/label.bin"
python3 - "$tmp/label.bin" <<'PY'
import sys
from preview import pages
data = open(sys.argv[1], 'rb').read()
image, = pages(data)
assert image.size == (816, 1218) and image.getextrema() == (0, 255)
assert data.endswith(b'PRINT 1,1\r\n')
PY
sudo apt-get purge -y munbyn-itpp941
test ! -e "$ppd"
test ! -e /usr/bin/munbyn-setup
test ! -e /usr/lib/cups/filter/itpp941.py
