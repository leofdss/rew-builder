#!/bin/sh
set -eu

script_path=$(readlink -f -- "$0")
if [ -n "${DISTROBOX_ENTER_PATH:-}" ] && [ -n "${CONTAINER_ID:-}" ]; then
    # Keep temporary paths and tool storage in the same namespace as Podman and Flatpak.
    exec distrobox-host-exec /usr/bin/env -u DISTROBOX_ENTER_PATH -u CONTAINER_ID "$script_path" "$@"
fi

project_dir=$(dirname "$script_path")
flatpak_dir=$project_dir/packaging/flatpak
common_dir=$project_dir/packaging/common
output_dir=$project_dir/dist
app_id=io.github.leofdss.REWBuilder
runtime_version=26.08
artifact=REW-5.31.3-x86_64.flatpak

if [ "$#" -ne 0 ]; then
    printf 'Usage: %s\n' "$0" >&2
    exit 2
fi
if [ "$(uname -m)" != x86_64 ]; then
    printf 'This Flatpak requires Linux x86_64.\n' >&2
    exit 1
fi
if ! command -v flatpak >/dev/null; then
    printf 'The build requires Flatpak.\n' >&2
    exit 1
fi

work_dir=$(mktemp -d)
output=
trap 'rm -rf -- "$work_dir"; if [ -n "$output" ]; then rm -f -- "$output"; fi' EXIT
trap 'exit 130' INT
trap 'exit 143' TERM
export XDG_CACHE_HOME="$work_dir/cache"

for ref in org.freedesktop.Sdk org.freedesktop.Platform; do
    if ! flatpak info "$ref//$runtime_version" >/dev/null 2>&1; then
        printf 'Install %s//%s from Flathub before building.\n' "$ref" "$runtime_version" >&2
        exit 1
    fi
done

mkdir -p "$output_dir"
output=$(mktemp "$output_dir/.$artifact.XXXXXXXX")

mkdir "$work_dir/inputs"
cp "$flatpak_dir/"* "$common_dir/build-inputs.txt" "$common_dir/fetch-build-input.sh" "$work_dir/inputs/"

flatpak build-init --arch=x86_64 "$work_dir/build" "$app_id" \
    org.freedesktop.Sdk org.freedesktop.Platform "$runtime_version"
flatpak build --share=network --bind-mount="/run/rew-build=$work_dir/inputs" "$work_dir/build" \
    sh -ec '
        cd /run/rew-build
        . ./fetch-build-input.sh
        read -r checksum filename url < build-inputs.txt
        [ "$filename" = rew-installer.sh ] || { printf "%s\n" "Missing REW installer input." >&2; exit 1; }
        fetch_build_input "$checksum" "$url" "$filename"
    '
flatpak build --bind-mount="/run/rew-build=$work_dir/inputs" "$work_dir/build" \
    sh /run/rew-build/install.sh "$app_id"
flatpak build-finish --command=rew --share=ipc --socket=x11 --socket=pulseaudio \
    --filesystem=xdg-documents --filesystem=xdg-download:ro "$work_dir/build"
flatpak build-export "$work_dir/repo" "$work_dir/build" stable
flatpak build-bundle --arch=x86_64 --runtime-repo=https://dl.flathub.org/repo/flathub.flatpakrepo \
    "$work_dir/repo" "$output" "$app_id" stable
chmod 0644 "$output"
mv -f -- "$output" "$output_dir/$artifact"
printf 'Flatpak: %s/%s\n' "$output_dir" "$artifact"
