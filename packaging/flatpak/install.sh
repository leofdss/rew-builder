#!/bin/sh
set -eu

app_id=$1
source_dir=/run/rew-build

mkdir -p /app/opt
sh "$source_dir/rew-installer.sh" -q -dir /app/opt/rew
test -x /app/opt/rew/roomeqwizard
rm -f /app/opt/rew/uninstall
install -Dm755 "$source_dir/rew" /app/bin/rew

icon=$(find /app/opt/rew/.install4j -type f -name '*roomeqwizard*.png' -print -quit)
if [ -z "$icon" ]; then
    icon=$(find /app/opt/rew/.install4j -type f -name '*.png' -print -quit)
fi
test -n "$icon"
install -Dm644 "$icon" "/app/share/icons/hicolor/256x256/apps/$app_id.png"
install -Dm644 "$source_dir/$app_id.desktop" "/app/share/applications/$app_id.desktop"
install -Dm644 "$source_dir/$app_id.metainfo.xml" "/app/share/metainfo/$app_id.metainfo.xml"
