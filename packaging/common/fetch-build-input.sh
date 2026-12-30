#!/bin/sh

fetch_build_input() (
    set -eu
    checksum=$1
    url=$2
    output=$3
    cache_dir=${XDG_CACHE_HOME:-$HOME/.cache}/rew-build
    cached=$cache_dir/$checksum

    mkdir -p "$cache_dir"
    if [ ! -f "$cached" ] || ! printf '%s  %s\n' "$checksum" "$cached" | sha256sum -c --status; then
        download=$(mktemp "$cache_dir/.download.XXXXXXXX")
        trap 'rm -f -- "$download"' EXIT
        trap 'exit 130' INT
        trap 'exit 143' TERM
        curl --fail --silent --show-error --location --retry 2 \
            --connect-timeout 10 --max-time 90 --output "$download" "$url"
        printf '%s  %s\n' "$checksum" "$download" | sha256sum -c
        mv -f -- "$download" "$cached"
    fi
    cp "$cached" "$output"
    printf '%s  %s\n' "$checksum" "$output" | sha256sum -c --status
)
