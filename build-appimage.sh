#!/bin/sh
set -eu

script_path=$(readlink -f -- "$0")
if [ -n "${DISTROBOX_ENTER_PATH:-}" ] && [ -n "${CONTAINER_ID:-}" ]; then
    # Keep temporary paths and tool storage in the same namespace as Podman and Flatpak.
    exec distrobox-host-exec /usr/bin/env -u DISTROBOX_ENTER_PATH -u CONTAINER_ID "$script_path" "$@"
fi

project_dir=$(dirname "$script_path")
appimage_dir=$project_dir/packaging/appimage
common_dir=$project_dir/packaging/common
builder=localhost/rew-build:bookworm-20261229

if [ "$#" -gt 1 ] || { [ "$#" -eq 1 ] && [ "$1" != --rebuild-env ]; }; then
    printf 'Usage: %s [--rebuild-env]\n' "$0" >&2
    exit 2
fi

if [ "$(uname -m)" != x86_64 ]; then
    printf 'This AppImage requires Linux x86_64.\n' >&2
    exit 1
fi
if [ "$(id -u)" -eq 0 ]; then
    printf 'Run this build as a regular user with rootless Podman.\n' >&2
    exit 1
fi
if ! command -v podman >/dev/null; then
    printf 'The build requires Podman.\n' >&2
    exit 1
fi

# The build context contains only recipes and download checksums.
build_context=$(mktemp -d)
trap 'rm -rf -- "$build_context"' EXIT
trap 'exit 130' INT
trap 'exit 143' TERM
cp "$appimage_dir/Containerfile" "$build_context/Containerfile.appimage"
cp "$common_dir/build-inputs.txt" "$common_dir/fetch-build-input.sh" "$build_context/"

if [ "$#" -eq 1 ]; then
    set -- --no-cache
fi
podman build --network=host "$@" -f "$build_context/Containerfile.appimage" \
    -t "$builder" "$build_context"

output_dir=$project_dir/dist
mkdir -p "$output_dir"
podman run --rm --pull=never --network=none --userns=keep-id \
    --cap-drop=all --security-opt=no-new-privileges --security-opt=label=disable \
    --mount "type=bind,source=$appimage_dir,destination=/work/packaging/appimage,ro" \
    --mount "type=bind,source=$common_dir,destination=/work/packaging/common,ro" \
    --mount "type=bind,source=$output_dir,destination=/work/dist" \
    "$builder" bash /work/packaging/appimage/pack.sh
printf 'AppImage output: %s\n' "$output_dir"
