# KWin Patches

An unofficial drag-and-drop patch for Arch Linux x86_64 on Plasma Wayland. Start dragging from a partially covered window without raising it over the drop target. A regular left click still raises the source on release. Tested baseline: Arch kwin 6.8.4-3.

Keep click raise enabled and select “Activate, pass click and raise on release” for the left button. This helps when focus follows the mouse. Test with two overlapping Dolphin windows, then try cancelling a drag with Esc and clicking again.

## Signed pacman repository

The [kwin-dnd repository](https://asikeida.github.io/kwin-patches-public/) offers signed packages and signed databases. See the [setup and rollback guide](docs/pacman.md). Verify the fingerprint independently before trusting the key globally. After setup, install with `sudo pacman -Syu kwin-dnd/kwin-deferred-raise-bin`. Use `sudo pacman -Syu` for future updates. Choose one installation method.

## Alternative Arch package

Review the [kwin-deferred-raise-bin recipe](aur/kwin-deferred-raise-bin/PKGBUILD) and run `makepkg -si` in that directory on a fully updated, matching Arch installation. This package provides and conflicts with kwin. Use only one installation method. Update the separate package through its recipe, or restore stock KWin with `sudo pacman -Syu extra/kwin`. Save your work and log out and in again after changing packages.

## Quick start

Use a fully updated Arch x86_64 system with the official extra/kwin package. Install git, curl, binutils, util-linux, pacman and sudo. Only install a package from a publisher you trust. The release is unofficial and has no Arch signature. Save your work and log out and back in after installing or rolling back.

```sh
git clone https://github.com/asikeida/kwin-patches-public.git
cd kwin-patches-public
./install.sh --dry-run
./install.sh
# After a system upgrade replaces the patch
./update.sh
```

Public assets download over HTTPS. Both entry points require a matching release. The update command skips an already patched installation and fast-forwards a clean main checkout when installation is needed. A dry run checks downloads, versions, checksums and the signed rollback package without changing Git or installing software.

## Local build

Install the build dependencies listed in [the CI setup](archlinux/ci.sh) on a fully updated Arch system. Run these commands from the repository root as an ordinary user.

```sh
./scripts/check-version.sh
./scripts/build.sh --prepare-only
JOBS=6 ./scripts/build.sh
./scripts/install.sh --dry-run
./scripts/install.sh
```

You can also run the installer directly to build a missing package. To use a prebuilt release instead, run `./scripts/download.sh` before installation. Only use a package if you trust its publisher. Local builds are not signed by Arch. Save your work, verify the proposed versions and log out and back in after installation. Keep the matching stock package and signature under `dist/<version>/rollback/`.

Run `./scripts/rollback.sh --dry-run` before `./scripts/rollback.sh` to restore the official package. Never copy an old library into a newer KWin installation. For desktop reminders after updates use `./scripts/reminder.sh enable` or `disable`. See [maintenance](docs/maintenance.md) for version constraints and automation.

Licensed under [GPL-2.0-or-later](LICENSE). See [source and license notices](NOTICE.md).
