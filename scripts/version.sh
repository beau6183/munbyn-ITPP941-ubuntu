#!/bin/bash
set -eu
tag=${1:-}
if [[ -z $tag ]]; then
    echo "0.1.0~alpha.2+git${GITHUB_RUN_NUMBER:?}"
elif [[ $tag =~ ^v(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)(-(alpha|beta|rc)\.[1-9][0-9]*)?$ ]]; then
    version=${tag#v}
    printf "%s\n" "$version" | tr "-" "~"
else
    echo 'Expected a tag like v1.2.3 or v1.2.3-beta.1' >&2
    exit 2
fi
