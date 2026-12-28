#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-2.0-or-later
# Fetch only the named assets of a published, tested Release. No signing secrets here.
set -euo pipefail
ver=${1:?version}
[[ $ver =~ ^[0-9]+\.[0-9]+\.[0-9]+-[0-9]+\.1$ ]]
repo=asikeida/kwin-patches-public
tag=kwin-$ver
asset="$tag-x86_64.pkg.tar.zst"
dest="$RUNNER_TEMP/repack"
mkdir "$dest"
gh release download "$tag" -R "$repo" --dir "$dest" -p SHA256SUMS -p TESTS.txt -p "$asset" -p deferred-dnd-raise.patch
(
    cd "$dest"
    for name in "$asset" TESTS.txt deferred-dnd-raise.patch; do
        hash=$(awk -v n="$name" 'NF==2 && $2==n {print $1}' SHA256SUMS)
        [[ $hash =~ ^[a-f0-9]{64}$ ]]
        printf '%s  %s\n' "$hash" "$name" | sha256sum -c -
    done
    [[ $(gh api "repos/$repo/releases/tags/$tag" --jq '.assets[] | select(.name == "SHA256SUMS") | .digest') == "sha256:$(sha256sum SHA256SUMS | cut -d' ' -f1)" ]]
)
unset GH_TOKEN
docker run --rm -v "$PWD:/project:ro" -v "$dest:/work" -e VERSION="$ver" \
    -e OWNER="$(id -u):$(id -g)" archlinux:base-devel bash -euc '
        pacman -Syu --noconfirm --needed archlinux-keyring python
        useradd -m builder
        chown -R builder:builder /work
        cd /work
        runuser -u builder -- env HOME=/home/builder /project/pacman/package.sh "$VERSION"
        chown -R "$OWNER" site
    '
