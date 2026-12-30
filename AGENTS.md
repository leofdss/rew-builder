# REW Builder

This repository builds local Linux x86-64 packages for Room EQ Wizard from the official installer.

## Layout

- Use `build-appimage.sh`, `build-flatpak.sh` and `install.sh` as the public commands.
- Keep format-specific recipes, launchers and desktop metadata in `packaging/appimage/` or `packaging/flatpak/`.
- Keep download URLs, checksums and shared download logic in `packaging/common/`.
- Write generated packages to `dist/`. Keep installers, binaries and temporary build files out of Git.

## Builds and validation

- Keep the AppImage build running through Dev Distrobox. Keep the Flatpak build running against the pinned Freedesktop SDK branch.
- When updating REW or the build tools, update the pinned URLs and SHA-256 checksums together.
- After changing a recipe, rebuild that format and run its `--check` command. For launcher changes, also verify the exported desktop entry and its icon.
- Keep REW packages for local use under the [upstream EULA](https://www.roomeqwizard.com/eula.html).

## Git

Write commit messages in English using [Conventional Commits](https://www.conventionalcommits.org/). Use `type(scope): description` with an imperative description. The scope is optional. Examples include `fix(appimage): install the desktop icon` and `docs: explain how to build the Flatpak`.
