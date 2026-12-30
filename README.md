# REW Builder

Build [Room EQ Wizard (REW)](https://www.roomeqwizard.com/) 5.31.3 for Linux x86-64 as an AppImage or Flatpak. The build scripts download the official installer and verify its SHA-256 checksum.

## Get the recipes

```sh
git clone git@github.com:leofdss/rew-builder.git
cd rew-builder
```

## AppImage

Requires [Dev Distrobox](https://github.com/leofdss/dev-distrobox) (`box`), Distrobox, Podman and curl. Use a checkout directory named `rew-builder` or `REW`, which match the entries in `distrobox.ini`.

```sh
./build-appimage.sh
./dist/REW-5.31.3-x86_64.AppImage --check
```

Run `./install.sh` to install a user copy of the AppImage, add the `rew` and `roomeqwizard` commands to Bash and Fish, and add **Room EQ Wizard (AppImage)** to the application menu. Use `./build-appimage.sh --rebuild-env` to replace the Dev Distrobox build container. On a host without working FUSE, run the binary with `--appimage-extract-and-run` or use the installed `rew` command.

The build uses a Debian 12 image pinned by digest and a dated Debian package snapshot. The AppImage includes Java 8 and its UI and audio libraries. It uses the host's PipeWire/PulseAudio service when available and can also see ALSA devices directly. REW stores preferences under `~/.java/.userPrefs/room eq wizard/` and logs and temporary measurements under `~/REW/`.

## Flatpak

Requires Flatpak, curl and the Freedesktop 26.08 SDK and runtime. If needed, add Flathub and install them for your user.

```sh
flatpak remote-add --user --if-not-exists flathub https://dl.flathub.org/repo/flathub.flatpakrepo
flatpak install --user flathub org.freedesktop.Sdk//26.08 org.freedesktop.Platform//26.08
```

```sh
./build-flatpak.sh
flatpak install --user ./dist/REW-5.31.3-x86_64.flatpak
flatpak run io.github.leofdss.REWBuilder
flatpak run io.github.leofdss.REWBuilder --check
```

The installed Flatpak appears as **Room EQ Wizard** in the application menu. It uses the host's PipeWire/PulseAudio service for playback and capture, including USB audio devices. Pick the input and output in your system sound settings when using the default REW device. The sandbox grants read/write access to Documents and read-only access to Downloads, for saving measurements and importing calibration files. Its preferences and logs live under `~/.var/app/io.github.leofdss.REWBuilder/data/`.

Both `--check` commands briefly capture audio from the selected microphone and discard it, then play one second of silence.

## Project layout

| Path | Contents |
| --- | --- |
| `build-appimage.sh`, `build-flatpak.sh`, `install.sh` | Commands to build and install |
| [`packaging/appimage/`](packaging/appimage/) | Debian build recipe, AppImage launcher and desktop entry |
| [`packaging/flatpak/`](packaging/flatpak/) | Flatpak install recipe, launcher and desktop metadata |
| [`packaging/common/`](packaging/common/) | Pinned downloads and checksum verification |
| `dist/` | Generated AppImage and Flatpak |

REW is distributed under the [upstream EULA](https://www.roomeqwizard.com/eula.html). Keep the installer and generated packages for local use and publish the build recipes on GitHub. The generated AppImage and Flatpak are ignored by Git.
