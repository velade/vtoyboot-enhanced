# vtoyboot-enhanced

An independently developed and maintained, **GPLv3**-licensed Linux boot helper for Ventoy-based virtual disk booting (originally derived from [vtoyboot](https://github.com/ventoy/vtoyboot) by `longpanda <admin@ventoy.net>`).

Versioning is tracked independently via the repository `VERSION` file.

## Features
- **Explicit target disk selection (`-d, --disk <dev>`)**: Specify the target disk or loop device (e.g. `/dev/loop1`, `/dev/vda`) so `vtoyboot.sh` works safely inside `arch-chroot` and multi-disk setups without touching `/dev/sda`.
- **UEFI-only mode (`--no-legacy-grub`)**: Skip Legacy BIOS GRUB MBR installation on UEFI-only deployments.
- **Non-interactive mode (`-y, --yes`)**: Designed for automated installers and scripted workflows.
- **Reliable root detection**: Uses `id -u` instead of `$USER` so chroot environments without `$USER` work out of the box.
- **Kernel version detection fix**: Properly compares major and minor kernel versions in `vtoyboot_need_proc_ibt()`.
- **`systemd`-based `mkinitcpio` hook support**: Automatically detects `systemd` initramfs via `add_systemd_unit` in `ventoy-install.sh`, installs `/usr/bin/ventoy-hook` and `ventoy-device-mapper.service` (ordered before `local-fs-pre.target` and `initrd-root-device.target`), and handles `sd-encrypt` in `/etc/mkinitcpio.conf`, while remaining compatible with traditional `udev`/BusyBox `mkinitcpio` hooks.

## Build & Release
Prebuilt upstream binaries are not stored in this repository. Instead, the build pipeline fetches and compiles required native tools (`vtoydump`, `vtoytool` from Ventoy, and `partx` from `util-linux`) and packages them together with the maintained scripts into a `.tar.zst` release archive.

### Dependencies (Arch Linux)
```bash
sudo pacman -S --needed base-devel git curl zstd util-linux-libs
```

### Build and Package
```bash
./scripts/pack-release.sh
```
By default, the release version is read from `VERSION` (or override via `./scripts/pack-release.sh <version>`). Output archives and checksums are written to `dist/`:
- `dist/vtoyboot-enhanced-<version>.tar.zst`
- `dist/vtoyboot-enhanced-<version>.tar.zst.sha256`

To rebuild only the native tools into `dist/tools/`:
```bash
./scripts/build-tools.sh
```

## License
Licensed under **GNU General Public License v3.0 (GPLv3)**.
- `Copyright (c) 2020, longpanda <admin@ventoy.net>`
- `Copyright (c) 2026, VELHLKJ`
