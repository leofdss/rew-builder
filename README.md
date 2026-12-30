# REW Builder

Build [Room EQ Wizard (REW)](https://www.roomeqwizard.com/) 5.31.3 for Linux x86-64 as an AppImage or Flatpak. The build scripts download the official installer and verify its SHA-256 checksum.

## Get the recipes

```sh
git clone git@github.com:leofdss/rew-builder.git
cd rew-builder
```

## AppImage

Requires rootless Podman. The build works from any checkout directory.

```sh
./build-appimage.sh
./dist/REW-5.31.3-x86_64.AppImage --check
```

Run `./install.sh` to install a user copy of the AppImage, add the `rew` and `roomeqwizard` commands to Bash and Fish, and add **Room EQ Wizard (AppImage)** to the application menu. Use `./build-appimage.sh --rebuild-env` to rebuild the builder image without cached layers. On a host without working FUSE, run the binary with `--appimage-extract-and-run` or use the installed `rew` command.

The build installs packages and fetches downloads inside a Debian 12 image pinned by digest and a dated Debian package snapshot. Packaging runs in a disposable Podman container with read-only recipes and a writable `dist/` mount. Podman keeps the builder image in its managed storage. The AppImage includes Java 8 and its UI and audio libraries. It uses the host's PipeWire/PulseAudio service when available and can also see ALSA devices directly. REW stores preferences under `~/.java/.userPrefs/room eq wizard/` and logs and temporary measurements under `~/REW/`.

## Flatpak

Requires Flatpak and the Freedesktop 26.08 SDK and runtime. If needed, add Flathub and install them for your user.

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

The SDK sandbox downloads and installs the REW files. The Flatpak CLI on the host creates and exports the bundle using a temporary build directory. The build writes the final bundle to `dist/` and removes its temporary directory.

The installed Flatpak appears as **Room EQ Wizard** in the application menu. It uses the host's PipeWire/PulseAudio service for playback and capture, including USB audio devices. Pick the input and output in your system sound settings when using the default REW device. The sandbox grants read/write access to Documents and read-only access to Downloads, for saving measurements and importing calibration files. Its preferences and logs live under `~/.var/app/io.github.leofdss.REWBuilder/data/`.

The build commands generate packages. Run `./install.sh` or `flatpak install` when you want to install one in your user session.

Both `--check` commands briefly capture audio from the selected microphone and discard it, then play one second of silence.

## Optional development environment

To open a development shell with [Dev Distrobox](https://github.com/leofdss/dev-distrobox), run `box` from a checkout named `rew-builder` or `REW`. The manifest uses the default Dev Distrobox image, `mcr.microsoft.com/devcontainers/base:ubuntu26.04`. If you already have a project container, `box rebuild` replaces it using the updated manifest.

The container exposes the host's Podman and Flatpak through `distrobox-host-exec`. Keep the checkout in your shared home directory and install the tools and Freedesktop runtimes on the host using the prerequisites above. [Distrobox documentation](https://distrobox.it/usage/distrobox-host-exec/)

Run the same build commands from the host or from the development shell:

```sh
./build-appimage.sh
./build-flatpak.sh
```

From Distrobox, the scripts run on the host so mounts and temporary directories are visible to the build tools. The AppImage still builds in its dedicated Debian container, and the Flatpak installer runs in the Freedesktop SDK sandbox. Both builds write to the checkout's `dist/` directory.

## Project layout

| Path | Contents |
| --- | --- |
| `build-appimage.sh`, `build-flatpak.sh`, `install.sh` | Commands to build and install |
| [`packaging/appimage/`](packaging/appimage/) | Debian build recipe, AppImage launcher and desktop entry |
| [`packaging/flatpak/`](packaging/flatpak/) | Flatpak install recipe, launcher and desktop metadata |
| [`packaging/common/`](packaging/common/) | Pinned downloads and checksum verification |
| `dist/` | Generated AppImage and Flatpak |

REW is distributed under the [upstream EULA](https://www.roomeqwizard.com/eula.html). Keep the installer and generated packages for local use and publish the build recipes on GitHub. The generated AppImage and Flatpak are ignored by Git.
