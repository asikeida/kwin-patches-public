#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-2.0-or-later
# Build in a throwaway Arch directory as a non-root user, without signing keys.
set -euo pipefail
root=$(cd "$(dirname "$0")/.." && pwd)
[[ $1 =~ ^([0-9]+\.[0-9]+\.[0-9]+)-([0-9]+\.1)$ ]]
ver=${BASH_REMATCH[1]} rel=${BASH_REMATCH[2]}
asset="kwin-$1-x86_64.pkg.tar.zst"
name=kwin-deferred-raise-bin
pkg="$name-$1-x86_64.pkg.tar.zst"
[[ $(pacman -Qp "$asset") == "kwin $1" ]]
[[ $(grep -c '^Totals:.* 0 failed, 0 skipped,' TESTS.txt) == 6 ]]
grep -Fxq '100% tests passed out of 6' TESTS.txt
for case in active-drop active-cancel inactive-cancel; do
    grep -Fq "PASS   : KWin::DndTest::sourceDoesNotRaiseOnDrag($case)" TESTS.txt
done
bsdtar -xOf "$asset" .PKGINFO > stock.info
python3 "$root/archlinux/metadata.py" "$ver" "$rel" --repository > PKGBUILD
cat >> PKGBUILD <<'BUILD'
options=(!strip !debug !lto !zipman !purge)
source=("kwin-$pkgver-$pkgrel-x86_64.pkg.tar.zst")
noextract=("${source[@]}")
package() {
    bsdtar -xf "${source[0]}" -C "$pkgdir" usr
}
BUILD
printf "sha256sums=('%s')\n" "$(sha256sum "$asset" | cut -d' ' -f1)" >> PKGBUILD
# This copies an already tested payload. The build container has no Plasma desktop.
export PACKAGER='KWin Deferred Raise <213184691+asikeida@users.noreply.github.com>'
export SOURCE_DATE_EPOCH="$(awk '$1=="builddate" {print $3}' stock.info)"
[[ $SOURCE_DATE_EPOCH =~ ^[0-9]+$ ]]
PKGEXT=.pkg.tar.zst PKGDEST="$PWD" SRCDEST="$PWD" BUILDDIR="$PWD" makepkg --nodeps --noconfirm
[[ $(pacman -Qp "$pkg") == "$name $1" ]]
python3 "$root/archlinux/verify.py" "$asset" "$pkg"
mkdir original rebuilt
bsdtar -xf "$asset" -C original usr
bsdtar -xf "$pkg" -C rebuilt usr
diff -qr --no-dereference original/usr rebuilt/usr
bsdtar -xOf "$pkg" .PKGINFO > rebuilt.info
diff <(grep -E '^(opt)?depend = ' stock.info) <(grep -E '^(opt)?depend = ' rebuilt.info)
grep -Fxq "provides = kwin=$1" rebuilt.info
grep -Fxq 'conflict = kwin' rebuilt.info
if grep -q '^replaces = ' rebuilt.info; then exit 1; fi
mkdir -p site/repo/x86_64
mv "$pkg" site/repo/x86_64/
cd site/repo/x86_64
repo-add kwin-dnd.db.tar.gz "$pkg"
# GitHub Pages serves regular files only. Ship .db/.files directly, not symlinks.
for ext in db files; do
    mv -fT "kwin-dnd.$ext.tar.gz" "kwin-dnd.$ext"
    [[ -s kwin-dnd.$ext && ! -L kwin-dnd.$ext ]]
done
