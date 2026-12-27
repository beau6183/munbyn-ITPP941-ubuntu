#!/bin/sh
# Stage files only. Queue setup is separate.
set -eu
cd "$(dirname "$0")"
prefix=${DESTDIR:-}/usr
/usr/bin/python3 -I -c 'from PIL import Image'
install -D -m 755 itpp941.py "$prefix/lib/cups/filter/itpp941.py"
install -D -m 644 itpp941.ppd "$prefix/share/ppd/itpp941/itpp941.ppd"
