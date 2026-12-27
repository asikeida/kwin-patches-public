#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-2.0-or-later
source "$(dirname "$0")/../scripts/common.sh"
version
official="$dist/rollback/$stock"
check_sum "$digest" "$official"
pacman-key --verify "$official.sig" "$official"
stage=$(mktemp -d "$dir/package.XXXXXXXX")
trap 'rm -rf -- "$stage"' EXIT
cd "$stage"
cp "$official" stock.pkg.tar.zst
cp "$dir/src/src/window.h" .
so="libkwin.so.$ver"
cp "$dir/build/bin/$so" .
ln -s "$so" libkwin.so.6
strip --strip-unneeded "$so"
if readelf -d "$so" | grep -E 'RPATH|RUNPATH'; then fail '库中残留构建路径'; fi
bsdtar -xf stock.pkg.tar.zst -C "$stage" usr
LD_LIBRARY_PATH="$stage" ldd -r usr/bin/kwin_wayland > link.log 2>&1
grep -F "libkwin.so.6 => $stage/libkwin.so.6 " link.log
if grep -E 'not found|undefined symbol' link.log; then fail '动态链接检查失败'; fi
# Copy the package metadata as data. Do not evaluate it as shell code.
bsdtar -xOf stock.pkg.tar.zst .PKGINFO > stock.info
python3 "$root/archlinux/metadata.py" "$ver" "$release" > PKGBUILD
cat "$root/archlinux/PKGBUILD.in" >> PKGBUILD
printf 'sha256sums=(%s)\n' "$(sha256sum stock.pkg.tar.zst "$so" window.h | cut -d' ' -f1 | xargs)" >> PKGBUILD
PKGDEST="$stage" SRCDEST="$stage" BUILDDIR="$stage" PKGEXT=.pkg.tar.zst \
    PACKAGER='Local KWin DnD build <local@localhost>' makepkg --noconfirm
[[ $(pacman -Qp "$pkg") == "kwin $custom" ]] || fail '输出包版本异常'
python3 "$root/archlinux/verify.py" stock.pkg.tar.zst "$pkg"
mkdir verify
bsdtar -xf "$pkg" -C verify
cmp window.h verify/usr/include/kwin/window.h
cmp "$so" "verify/usr/lib/$so"
# Compare everything else, including symlink targets.
cp "$so" "usr/lib/$so"
cp window.h usr/include/kwin/window.h
diff -qr --no-dereference usr verify/usr
"$root/scripts/test.sh" "$stage/verify/usr/lib" | sed -n -E '/(Test #|tests passed|Totals:|Total Test time|PASS   :)/p' | tee TESTS.txt
cp "$root/patches/deferred-dnd-raise.patch" .
tar -C "$dir" -czf "kwin-$custom-source.tar.gz" src PKGBUILD
sha256sum "$pkg" deferred-dnd-raise.patch "kwin-$custom-source.tar.gz" TESTS.txt > SHA256SUMS
# Publish the manifest last. Incomplete output must not look ready to install.
cp "$pkg" deferred-dnd-raise.patch "kwin-$custom-source.tar.gz" TESTS.txt "$dist/"
cp SHA256SUMS "$dist/"
echo "完成：$dist/$pkg"
