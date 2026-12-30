#!/bin/bash
set -euo pipefail

export PATH=/usr/bin:/bin
export LC_ALL=C.UTF-8

appimage_dir=$(dirname "$(readlink -f -- "$0")")
project_dir=$(CDPATH= cd -- "$appimage_dir/../.." && pwd -P)
output_dir=$project_dir/dist
recipe=/opt/rew-build/Containerfile.appimage
if ! cmp -s "$recipe" "$appimage_dir/Containerfile" ||
    ! cmp -s /opt/rew-build/build-inputs.txt "$project_dir/packaging/common/build-inputs.txt"; then
    printf 'Build environment does not match this project. Run ./build-appimage.sh --rebuild-env.\n' >&2
    exit 1
fi

artifact=REW-5.31.3-x86_64.AppImage
mkdir -p "$output_dir"
work_dir=$(mktemp -d)
output=$(mktemp "$output_dir/.$artifact.XXXXXXXX")
trap 'rm -rf -- "$work_dir"; rm -f -- "$output"' EXIT
trap 'exit 130' INT
trap 'exit 143' TERM

appdir=$work_dir/REW.AppDir
triplet=x86_64-linux-gnu
system_lib=/usr/lib/$triplet
app_lib=$appdir/usr/lib
install -d "$appdir/opt" "$appdir/usr/bin" "$app_lib/alsa-lib" "$appdir/usr/share"
tar -C /opt --exclude=rew/uninstall -cf - rew | tar -C "$appdir/opt" -xf -
install -m 755 "$appimage_dir/AppRun" "$appdir/AppRun"
install -m 755 /usr/bin/{arecord,aplay,pactl} "$appdir/usr/bin/"
install -m 755 "$system_lib/alsa-lib/libasound_module_pcm_pulse.so" "$app_lib/alsa-lib/"
ln -s libasound_module_pcm_pulse.so "$app_lib/alsa-lib/libasound_module_ctl_pulse.so"

# Dependencies loaded through dlopen do not appear in the Java launcher's ldd.
roots=(
    "$appdir/usr/bin/"*
    "$appdir/opt/rew/"*.so
    "$app_lib/alsa-lib/"*.so
    "$system_lib"/lib{asound,fontconfig,gtk-3,usb-1.0,Xrender,Xtst,Xi,Xrandr}.so.*
)
while IFS= read -r -d '' file; do
    roots+=("$file")
done < <(find "$appdir/opt/rew/jre" -type f \( -name '*.so' -o -name java \) -print0)

{
    for library in "${roots[@]}"; do
        case $library in
            "$system_lib"/*) printf '%s %s\n' "${library##*/}" "$library" ;;
            *_aarch64.so) continue ;;
        esac
        ldd "$library" | awk '$2 == "=>" && $3 ~ /^\// {print $1, $3}'
    done
} | sort -u > "$work_dir/libraries.txt"

while read -r soname path; do
    # The host supplies its ELF loader and C library as a matched set.
    case $soname in
        ld-linux*|libc.so.*|libdl.so.*|libm.so.*|libpthread.so.*|librt.so.*|libresolv.so.*|libutil.so.*|libanl.so.*)
            continue ;;
    esac
    install -m 644 "$path" "$app_lib/$soname"
done < "$work_dir/libraries.txt"

cp -a /usr/share/alsa "$appdir/usr/share/"
cp -a /usr/share/fontconfig /usr/share/fonts "$appdir/usr/share/"
ln -s ../../../../usr/share/fonts/truetype/dejavu "$appdir/opt/rew/jre/lib/fonts"
# Skip the system and user configuration hooks, which can load host-only plugins.
sed -i '/^@hooks \[/,/^\]/d' "$appdir/usr/share/alsa/alsa.conf"
cp "$appdir/usr/share/alsa/alsa.conf" "$appdir/usr/share/alsa/alsa-pulse.conf"
printf '\npcm.!default { type pulse }\nctl.!default { type pulse }\n' >> "$appdir/usr/share/alsa/alsa-pulse.conf"

cat > "$appdir/usr/share/rew-fonts.conf" <<'FONTS'
<?xml version="1.0"?>
<!DOCTYPE fontconfig SYSTEM "urn:fontconfig:fonts.dtd">
<fontconfig>
  <dir>/usr/share/fonts</dir>
  <cachedir>/var/cache/fontconfig</cachedir>
  <include ignore_missing="yes" prefix="relative">fontconfig/conf.avail/60-latin.conf</include>
</fontconfig>
FONTS
mkdir -p "$appdir/var/cache/fontconfig"
FONTCONFIG_FILE=/usr/share/rew-fonts.conf FONTCONFIG_PATH=/usr/share/fontconfig \
    fc-cache --sysroot "$appdir" --force

install -m 644 "$appimage_dir/rew.desktop" "$appdir/rew.desktop"
icon=$(find /opt/rew/.install4j -type f -name '*roomeqwizard*.png' -print -quit)
if [[ -z $icon ]]; then
    icon=$(find /opt/rew/.install4j -type f -name '*.png' -print -quit)
fi
test -n "$icon"
install -m 644 "$icon" "$appdir/rew.png"
ln -s rew.png "$appdir/.DirIcon"

ARCH=x86_64 VERSION=5.31.3 APPIMAGE_EXTRACT_AND_RUN=1 \
    /opt/rew-build/appimagetool --runtime-file /opt/rew-build/appimage-runtime \
    "$appdir" "$output"
chmod 0755 "$output"
"$output" --appimage-version
mv -f -- "$output" "$output_dir/$artifact"
printf 'AppImage: %s/%s\n' "$output_dir" "$artifact"
