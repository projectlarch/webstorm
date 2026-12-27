# WebStorm AppImage

[WebStorm](https://www.jetbrains.com/webstorm/), JetBrains' JavaScript and TypeScript IDE, as a
single AppImage for Larch OS. It is built from JetBrains' official Linux tarballs; nothing is
recompiled. Releases have the same version as WebStorm: `v2026.3.2` contains WebStorm 2026.3.2.

This is an unofficial build, not affiliated with or endorsed by JetBrains.

## Commands

| Name it is started as | Runs |
|---|---|
| `webstorm` | WebStorm |
| anything else, e.g. `WebStorm-2026.3.2-x86_64.AppImage` | WebStorm |

All arguments are passed through unchanged, so `webstorm .`, `webstorm --line 10 file.ts`,
`webstorm diff a b` and `webstorm --wait file` work. `webstorm --help` lists the rest.

<!-- Exposed commands, one per line, for app managers such as Sawmill: -->
Exposed commands:

```
webstorm
```

## Install

With [Sawmill](https://github.com/projectlarch/sawmill): search for WebStorm and install it. Sawmill
adds the launcher and the `webstorm` command, and offers new versions as updates.

By hand:

1. Download `WebStorm-<version>-<arch>.AppImage` (`x86_64` or `aarch64`) from the
   [latest release](https://github.com/projectlarch/webstorm/releases/latest). Optionally check it
   against `SHA256SUMS` from the same release:

   ```sh
   sha256sum --ignore-missing -c SHA256SUMS
   ```

2. Put it somewhere permanent, make it executable and link the command:

   ```sh
   mkdir -p ~/.local/share/appimages ~/.local/bin
   mv ~/Downloads/WebStorm-*-x86_64.AppImage ~/.local/share/appimages/WebStorm.AppImage
   chmod +x ~/.local/share/appimages/WebStorm.AppImage
   ln -s ~/.local/share/appimages/WebStorm.AppImage ~/.local/bin/webstorm
   ```

To update, replace the file. Settings and plugins are in your home folder (`~/.config/JetBrains`,
`~/.local/share/JetBrains`), not in the AppImage.

## Notes

- **Requirements:** Larch OS. FUSE mounts the AppImage; without it, set `APPIMAGE_EXTRACT_AND_RUN=1`
  (this unpacks 3.6 GB on every start).
- **Bundled:** WebStorm with its own Java runtime. System libraries come from Larch OS.
- **Updates:** WebStorm's own updater is turned off, because an AppImage is read-only. Plugins
  still update from inside WebStorm.
- **Don't use Tools → Create Desktop Entry.** The launcher it makes points into the temporary mount and
  stops working when WebStorm closes. Sawmill makes a working one.
- **License:** WebStorm asks you to accept JetBrains' agreement on first start. It is free for
  non-commercial use; commercial use needs a subscription.

## Releases

A daily workflow asks JetBrains for the newest stable version (no EAP builds). If this repository
has no release for it, the workflow builds both architectures and publishes `v<WebStorm version>`
with the AppImages, their `.zsync` files and `SHA256SUMS`. Packaging fixes are published by running the
workflow by hand with **force**, which overwrites the current release's files.

The 3 newest releases are kept; older ones are deleted, with their tags, after a new one is published.

The AppImages carry update information
(`gh-releases-zsync|projectlarch|webstorm|latest|WebStorm-*-<arch>.AppImage.zsync`) for AppImage updaters.

## Building locally

Needs about 7 GB of disk. The output goes to `dist/`.

```sh
podman run --rm -v "$PWD:/src:Z" -w /src registry.fedoraproject.org/fedora:45 sh -c '
  dnf -y install --setopt=install_weak_deps=False tar gzip python3 librsvg2-tools file \
    fontconfig freetype libX11 libXext libXi libXrender libXtst alsa-lib &&
  ./build.sh'
```

Set `WEBSTORM_VERSION` (`-e WEBSTORM_VERSION=2026.3.1`) for a version other than the latest.

| File | Purpose |
|---|---|
| `build.sh` | downloads, verifies and packs WebStorm |
| `latest-version.sh` | prints the newest stable WebStorm version |
| `appdir/AppRun` | entry point; also restarts WebStorm when it asks to be restarted |
| `appdir/webstorm.desktop` | AppImage metadata |
| `.github/workflows/build.yml` | daily check, build and release |

## License

The packaging in this repository is MIT licensed (see `LICENSE`). WebStorm is proprietary software of
JetBrains s.r.o. under the [JetBrains User Agreement](https://www.jetbrains.com/legal/docs/toolbox/user/);
the licenses of the third-party components it includes are inside the AppImage
(`opt/webstorm/license/`). WebStorm and its logo are trademarks of JetBrains s.r.o.
