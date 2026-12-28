#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-2.0-or-later
source "$(dirname "$0")/common.sh"
(( EUID != 0 )) || fail '请用普通用户构建'
version
mkdir -p "$dir" "$dist/rollback"
cd "$dir"
official="$dist/rollback/$stock"
download "$url" "$official" "$digest"
printf '%s' "$sig" | base64 -d > "$official.sig"
pacman-key --verify "$official.sig" "$official"
hash=$(bsdtar -xOf "$official" .BUILDINFO | awk '$1=="pkgbuild_sha256sum"{print $3}')
download "https://gitlab.archlinux.org/archlinux/packaging/packages/kwin/-/raw/$base/PKGBUILD" PKGBUILD "$hash"
# Only evaluate the recipe matched to the signed Arch package. Require a pinned
# checksum for every build input, including distribution patches.
(
    set +u
    source ./PKGBUILD
    [[ $pkgname == kwin && $pkgver-$pkgrel == "$base" ]] || fail '发行版配方版本不匹配'
    for i in "${!source[@]}"; do
        item=${source[i]}
        [[ $item != *.sig && $item != *.asc ]] || continue
        name=${item##*/}
        [[ $item != *::* ]] || name=${item%%::*}
        [[ $name =~ ^[a-zA-Z0-9][a-zA-Z0-9._+-]+$ && $name != PKGBUILD ]] || fail "不支持的文件名 $name"
        # Some runners cannot fetch KDE GitLab commit patches. Never relax the
        # digest check from the distribution recipe authenticated above.
        cached="$root/archlinux/sources/$name"
        if [[ $name == *.patch && -f $cached ]]; then
            cp "$cached" "$name.part"
            check_sum "${sha256sums[i]}" "$name.part"
            mv -f -- "$name.part" "$name"
        else
            download "${item#*::}" "$name" "${sha256sums[i]}"
        fi
    done
    tarball="kwin-$ver.tar.xz"
    [[ " ${source[*]} " == *"/$tarball "* ]] || fail 'KDE 源码包布局已改变，请检查配方'
    temp=$(mktemp -d "$dir/prepare.XXXXXXXX")
    trap 'rm -rf -- "$temp"' EXIT
    export srcdir=$temp startdir=$dir
    for item in "${source[@]}"; do
        [[ $item != *.sig && $item != *.asc ]] || continue
        name=${item##*/}
        [[ $item != *::* ]] || name=${item%%::*}
        ln -s "$dir/$name" "$temp/$name"
    done
    cd "$temp"
    bsdtar -xf "$tarball"
    if declare -F prepare >/dev/null; then prepare; fi
    cd "kwin-$ver"
    patch -p1 --fuzz=0 --batch --forward < "$root/patches/deferred-dnd-raise.patch"
    # Preserve timestamps on repeat builds, but never reuse a modified source tree.
    if [[ -d $dir/src ]] && diff -qr --no-dereference . "$dir/src" >/dev/null; then exit 0; fi
    if [[ -d $dir/build ]]; then mv "$dir/build" "$temp/old-build"; fi
    if [[ -d $dir/src ]]; then mv "$dir/src" "$temp/old"; fi
    mv "$temp/kwin-$ver" "$dir/src"
)
