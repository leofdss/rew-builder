#!/bin/sh

fetch_build_input() (
    set -eu
    checksum=$1
    url=$2
    output=$3
    download=$(mktemp "$output.XXXXXXXX")
    trap 'rm -f -- "$download"' EXIT
    trap 'exit 130' INT
    trap 'exit 143' TERM

    curl --fail --silent --show-error --location --retry 2 \
        --connect-timeout 10 --max-time 90 --output "$download" "$url"
    printf '%s  %s\n' "$checksum" "$download" | sha256sum -c
    mv -f -- "$download" "$output"
)
