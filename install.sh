#!/bin/sh
set -eu

project_dir=$(dirname "$(readlink -f -- "$0")")
artifact=REW-5.31.3-x86_64.AppImage
data_dir=${XDG_DATA_HOME:-$HOME/.local/share}
appimage_dir=$data_dir/rew/appimages
installed_appimage=$appimage_dir/$artifact
built_appimage=$project_dir/dist/$artifact
desktop_id=io.github.leofdss.REWBuilder.AppImage
bin_dir=$HOME/.local/bin
fish_config=${XDG_CONFIG_HOME:-$HOME/.config}/fish/conf.d

install_appimage() (
    if [ ! -x "$built_appimage" ]; then
        "$project_dir/build-appimage.sh"
    fi
    mkdir -p "$appimage_dir"
    output=$(mktemp "$appimage_dir/.$artifact.XXXXXXXX")
    trap 'rm -f -- "$output"' EXIT
    trap 'exit 130' INT
    trap 'exit 143' TERM
    install -m 755 "$built_appimage" "$output"
    mv -f -- "$output" "$installed_appimage"
)

install_desktop_entry() (
    work_dir=$(mktemp -d)
    trap 'rm -rf -- "$work_dir"' EXIT
    trap 'exit 130' INT
    trap 'exit 143' TERM
    cd "$work_dir"
    "$installed_appimage" --appimage-extract rew.png >/dev/null
    install -Dm644 squashfs-root/rew.png "$data_dir/icons/hicolor/256x256/apps/$desktop_id.png"

    # Escape the executable path for the desktop entry's quoted Exec argument.
    launcher=$(printf '%s' "$bin_dir/rew" | sed 's/%/%%/g; s/\\/\\\\\\\\/g; s/["`$]/\\\\&/g')
    sed -e 's/^Name=.*/Name=Room EQ Wizard (AppImage)/' \
        -e "s/^Icon=.*/Icon=$desktop_id/" -e '/^Exec=/d' \
        "$project_dir/packaging/appimage/rew.desktop" > "$work_dir/$desktop_id.desktop"
    printf 'Exec="%s"\n' "$launcher" >> "$work_dir/$desktop_id.desktop"
    install -Dm644 "$work_dir/$desktop_id.desktop" "$data_dir/applications/$desktop_id.desktop"
)

add_bash_path() {
    startup_file=$1
    if ! grep -qFx '# REW user PATH' "$startup_file" 2>/dev/null; then
        cat >> "$startup_file" <<'BASH_PATH'

# REW user PATH
case ":$PATH:" in
    *":$HOME/.local/bin:"*) ;;
    *) export PATH="$HOME/.local/bin:$PATH" ;;
esac
BASH_PATH
    fi
}

case ${0##*/} in
    rew|roomeqwizard)
        [ -x "$installed_appimage" ] || install_appimage
        if [ ! -r /dev/fuse ] || [ ! -w /dev/fuse ] || ! command -v fusermount3 >/dev/null; then
            export APPIMAGE_EXTRACT_AND_RUN=1
        fi
        exec "$installed_appimage" "$@"
        ;;
esac

if [ "$(id -u)" -eq 0 ]; then
    printf 'Execute a instalação como usuário da sessão gráfica, sem sudo.\n' >&2
    exit 1
fi

for name in rew roomeqwizard; do
    launcher=$bin_dir/$name
    if [ -e "$launcher" ] || [ -L "$launcher" ]; then
        if [ ! -L "$launcher" ] || [ "$(readlink -f -- "$launcher")" != "$project_dir/install.sh" ]; then
            printf 'Já existe um arquivo em %s.\n' "$launcher" >&2
            exit 1
        fi
    fi
done

if [ -x "$built_appimage" ] || [ ! -x "$installed_appimage" ]; then
    install_appimage
fi
mkdir -p "$bin_dir" "$fish_config"
for name in rew roomeqwizard; do
    launcher=$bin_dir/$name
    [ -L "$launcher" ] || ln -s "$project_dir/install.sh" "$launcher"
done

# Bash reads the first existing login file in this order.
for login_file in "$HOME/.bash_profile" "$HOME/.bash_login" "$HOME/.profile"; do
    [ -f "$login_file" ] && break
done
add_bash_path "$HOME/.bashrc"
add_bash_path "$login_file"
cat > "$fish_config/rew-path.fish" <<'FISH_PATH'
fish_add_path --global --prepend --path $HOME/.local/bin
FISH_PATH
install_desktop_entry
printf 'REW instalado. Abra um novo terminal e execute rew.\n'
