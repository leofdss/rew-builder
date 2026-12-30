#!/bin/sh
set -eu

project_dir=$(dirname "$(readlink -f -- "$0")")
appimage_dir=$project_dir/packaging/appimage
common_dir=$project_dir/packaging/common
builder=$(sed -n 's/^image=//p' "$project_dir/distrobox.ini")

if [ "$#" -gt 1 ] || { [ "$#" -eq 1 ] && [ "$1" != --rebuild-env ]; }; then
    printf 'Usage: %s [--rebuild-env]\n' "$0" >&2
    exit 2
fi

if [ "$(uname -m)" != x86_64 ]; then
    printf 'This AppImage requires Linux x86_64.\n' >&2
    exit 1
fi
if ! command -v box >/dev/null || ! command -v distrobox >/dev/null || ! command -v podman >/dev/null || ! command -v curl >/dev/null; then
    printf 'The build requires Dev Distrobox (box), Distrobox, Podman and curl.\n' >&2
    exit 1
fi

# Keep the build context small even when a packaged AppImage is present.
build_context=$(mktemp -d)
trap 'rm -rf -- "$build_context"' EXIT
trap 'exit 130' INT
trap 'exit 143' TERM
cp "$appimage_dir/Containerfile" "$build_context/Containerfile.appimage"
cp "$common_dir/build-inputs.txt" "$build_context/"
mkdir -p "$build_context/inputs"
. "$common_dir/fetch-build-input.sh"
while read -r checksum filename url; do
    fetch_build_input "$checksum" "$url" "$build_context/inputs/$filename"
    printf '%s  %s\n' "$checksum" "$filename" >> "$build_context/inputs/SHA256SUMS"
done < "$common_dir/build-inputs.txt"
podman build -f "$build_context/Containerfile.appimage" \
    -t "$builder" "$build_context"

cd "$project_dir"
if [ "$#" -eq 1 ]; then
    DBX_CONTAINER_MANAGER=podman box --backend distrobox rebuild
fi
DBX_CONTAINER_MANAGER=podman box --backend distrobox -- bash ./packaging/appimage/pack.sh
