#!/bin/bash
set -euo pipefail
if [[ $# -gt 0 ]]; then set -- "$(realpath "$1")"; fi
cd "$(dirname "$0")"
dir=$(mktemp -d)
echo "Captures in $dir"
python3 -m unittest -v
cupstestppd -I filters itpp941.ppd
for size in w283h283 w288h432; do
    base="$dir/$size"
    if [[ $# == 0 ]]; then
        if [[ $size == w283h283 ]]; then
            sed 's/288 432/283 283/; s/setpagedevice/setpagedevice 1 0.655 scale/' sample.ps | ps2pdf - "$base.pdf"
        else
            ps2pdf sample.ps "$base.pdf"
        fi
    fi
    cupsfilter -p itpp941.ppd -o PageSize="$size" -o fit-to-page \
        -m application/vnd.cups-raster "${1:-$base.pdf}" \
        >"$base.ras" 2>"$base.log" || { tail "$base.log"; exit 1; }
    ./itpp941.py 1 test sample 1 "" <"$base.ras" >"$base.bin"
    python3 preview.py "$base" <"$base.bin"
    if [[ -n ${VENDOR_PPD:-} ]]; then
        PPD="$VENDOR_PPD" PRINTER=Munbyn_ITPP941 \
            /usr/lib/cups/filter/Munbyn/Filter/rastertolabel 1 test sample 1 "PageSize=$size" \
            <"$base.ras" >"$base.vendor" 2>"$base.vendor.log"
        sed '1d' "$base.vendor" | cmp - "$base.bin"
        echo "$size matched vendor after REM line"
    fi
done
