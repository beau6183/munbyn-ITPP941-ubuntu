#!/bin/bash
# Compatible with macOS Bash 3.2. Only queue creation needs privileges.
set -eo pipefail
export LC_ALL=C

fail() { printf '%s\n' "$*" >&2; exit 1; }
usage() {
    echo 'Usage: ./setup-macos.sh [--dry-run] [--name LOCAL_NAME] [--uri ipp[s]://HOST:PORT/printers/QUEUE]'
}

dry=no
name=Munbyn_IPP
uri=
while (($#)); do
    case "$1" in
        --dry-run) dry=yes ;;
        --name|--uri)
            [[ -n ${2:-} ]] || fail "Missing value for $1"
            if [[ $1 == --name ]]; then name=$2; else uri=$2; fi
            shift ;;
        -h|--help) usage; exit 0 ;;
        *) usage >&2; exit 2 ;;
    esac
    shift
done

[[ $name =~ ^[A-Za-z0-9_][A-Za-z0-9_.-]*$ ]] || fail 'Invalid local queue name.'
valid_uri() {
    [[ $1 =~ ^ipps?://[A-Za-z0-9][-A-Za-z0-9.]*(:([0-9]{1,5}))?/printers/[A-Za-z0-9_][-A-Za-z0-9_.]*$ ]]
}

if [[ -z $uri ]]; then
    echo 'Looking for shared Munbyn printers on Bonjour...'
    choices=()
    while IFS= read -r candidate; do
        valid_uri "$candidate" || continue
        choices+=("$candidate")
        printf '  %d) %s\n' "${#choices[@]}" "$candidate"
    done < <(ippfind -T 4 _ipps._tcp _ipp._tcp --remote \
        '(' --name 'munbyn|itpp941' --or --uri 'munbyn|itpp941' --or --txt-ty 'munbyn|itpp941' ')' \
        --print | sort -ru)
    ((${#choices[@]})) || fail 'No matching queues found. Try --uri with the shared CUPS address.'
    read -r -p 'Choose a number (Enter cancels): ' choice || exit 1
    [[ -n $choice ]] || exit 0
    [[ $choice =~ ^[1-9][0-9]{0,4}$ ]] && ((choice <= ${#choices[@]})) || fail 'Invalid selection.'
    uri=${choices[choice-1]}
fi

valid_uri "$uri" || fail 'Expected an IPP or IPPS URL ending in /printers/QUEUE.'
printf 'Checking %s\n' "$uri"
ipptool -T 8 -t "$uri" /usr/share/cups/ipptool/get-printer-attributes.test ||
    fail 'Cannot query the shared printer. Check its address, sharing and certificate.'

# Check the local scheduler even if CUPS_SERVER points elsewhere.
check_local() {
    local devices existing
    devices=$(lpstat -h localhost -v 2>&1) || {
        [[ $devices == 'lpstat: No destinations added.' ]] || fail "$devices"
        devices=
    }
    # Bonjour often advertises the same queue over both IPP and IPPS.
    existing=$(awk -v u="${uri#*:}" '
        $NF ~ /^ipps?:/ {
            addr=$NF
            sub(/^ipps?:/, "", addr)
            if (addr == u) {sub(/:$/, "", $3); print $3; exit}
        }' <<< "$devices")
    if [[ -n $existing ]]; then
        echo "Already connected as $existing. No changes made."
        exit 0
    fi
    if awk -v n="$name:" 'tolower($3)==tolower(n) {found=1} END {exit !found}' <<< "$devices"; then
        fail "Local name $name is in use. Choose another with --name."
    fi
}
check_local
cmd=(lpadmin -h localhost -p "$name" -E -v "$uri" -m everywhere)
printf 'Proposed command: sudo'
printf ' %q' "${cmd[@]}"
printf '\n'
[[ $dry == no ]] || exit 0
read -r -p 'Add this printer to your Mac? [y/N] ' answer || exit 1
case "$answer" in y|Y|yes|YES) ;; *) exit 0 ;; esac
check_local
sudo "${cmd[@]}"
lpstat -h localhost -v "$name"
printf 'Added %s. Check the paper size in the print dialog.\n' "$name"
