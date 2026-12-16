# vtoyboot-enhanced

An independently maintained, **GPLv3**-licensed enhanced edition of [vtoyboot](https://github.com/ventoy/vtoyboot) (originally created by `longpanda <admin@ventoy.net>`).

## Enhancements over upstream `vtoyboot 1.0.36`
- **`-d, --disk <dev>`**: Explicitly specify the target disk/loop device (e.g. `/dev/loop1`, `/dev/vda`) so `vtoyboot.sh` works safely inside `arch-chroot` and multi-disk environments without touching `/dev/sda`.
- **`--no-legacy-grub`**: Skip Legacy BIOS GRUB MBR installation on UEFI-only deployments.
- **`-y, --yes`**: Non-interactive mode for automated installers.
- **Reliable root detection**: Uses `id -u` instead of `$USER` so chroot environments without `$USER` work out-of-the-box.
- **Kernel version check fix**: Fixed upstream `vtMajor` vs `vtMinor` typo in `vtoyboot_need_proc_ibt()`.
- **`systemd`-based `mkinitcpio` hook support**: Automatically detects `systemd` initramfs via `add_systemd_unit` in `ventoy-install.sh`, installs `/usr/bin/ventoy-hook` and `ventoy-device-mapper.service` (ordered before `local-fs-pre.target` and `initrd-root-device.target`), and handles `sd-encrypt` in `/etc/mkinitcpio.conf`, while remaining fully backward-compatible with traditional `udev`/BusyBox `mkinitcpio` hooks.

## License
Licensed under **GNU General Public License v3.0 (GPLv3)**, preserving original copyright:
- `Copyright (c) 2020, longpanda <admin@ventoy.net>`
- `Copyright (c) 2026, VELHLKJ`
