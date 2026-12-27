#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-2.0-or-later
# Inside a disposable Arch container only. The host passes no GitHub credentials.
set -euo pipefail
[[ -f /.dockerenv && -d /source && -d /out ]] || exit 1
as_builder() {
    cd /home/builder
    runuser -u builder -- env HOME=/home/builder JOBS=3 "$@"
}
case ${1:-} in
prepare)
    pacman -Syu --noconfirm --needed archlinux-keyring
    pacman -S --noconfirm --needed base-devel git cmake ninja python kwin extra-cmake-modules \
        kdoctools plasma-wayland-protocols vulkan-headers vulkan-swrast wayland-protocols \
        xorg-xwayland xorg-xauth qt6-wayland kpipewire dbus ttf-dejavu breeze-cursors oxygen-cursors
    dbus-uuidgen --ensure
    useradd --create-home builder
    chown builder:builder /dev/udmabuf
    cd /home/builder
    cp -r /source/. .
    chown -R builder:builder /home/builder
    base=$(pacman -Q kwin | cut -d' ' -f2)
    [[ $base == "$EXPECTED" ]] || { echo "Mirror has $base, expected $EXPECTED"; exit 1; }
    as_builder bash -ec '
        test -r /usr/share/icons/breeze_cursors/cursors/left_ptr
        test -r /usr/share/icons/Oxygen_Blue/cursors/left_ptr
        exec 3<>/dev/udmabuf
        exec 3>&-
    '
    as_builder ./tests/render.sh
    ;;
build)
    as_builder ./scripts/build.sh
    ;;
verify)
    as_builder ./tests/guards.sh
    cp /home/builder/dist/"$EXPECTED"/{SHA256SUMS,TESTS.txt,*.patch,*.pkg.tar.zst,*-source.tar.gz} /out/
    ;;
*) exit 2 ;;
esac
