#!/bin/bash
# Stand-ins for Bonjour, IPP and CUPS. No network or admin access needed.
set -eu
cd "$(dirname "$0")"
export uri_test=ipp://printserver.local:631/printers/ITPP941
ippfind() { echo "$uri_test"; }
ipptool() { [[ ${offline:-no} == no ]]; }
lpstat() { echo "${mock_devices:-}"; }
sudo() { echo "mock sudo $*"; }
export -f ippfind ipptool lpstat sudo
run_setup() { /bin/bash ./setup-macos.sh "$@"; }
result=$(printf '1\ny\n' | run_setup)
[[ $result == *"mock sudo lpadmin -h localhost -p Munbyn_IPP -E -v $uri_test -m everywhere"* ]]
result=$(run_setup --dry-run --uri "$uri_test")
[[ $result == *'Proposed command'* && $result != *'mock sudo'* ]]
result=$(run_setup --uri "$uri_test" <<< n)
[[ $result != *'mock sudo'* ]]
export mock_devices="device for Existing: ${uri_test/ipp:/ipps:}"
result=$(run_setup --uri "$uri_test" <<< y)
[[ $result == *'Already connected as Existing'* && $result != *'mock sudo'* ]]
if run_setup --uri "$uri_test" --name 'bad name' 2>/dev/null; then exit 1; fi
export mock_devices='device for munbyn_ipp: ipp://other.local/printers/other'
if run_setup --uri "$uri_test" <<< y 2>/dev/null; then exit 1; fi
if run_setup --uri file:///tmp/example 2>/dev/null; then exit 1; fi
unset mock_devices
if offline=yes run_setup --uri "$uri_test" <<< y 2>/dev/null; then exit 1; fi
echo 'Setup checks passed.'
