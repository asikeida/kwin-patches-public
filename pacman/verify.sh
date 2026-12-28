#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-2.0-or-later
# Verify a fresh download independently of system keyrings and configured mirrors.
set -euo pipefail
root=$(cd "$(dirname "$0")" && pwd)
version=${1:?expected version}
[[ $version =~ ^[0-9]+\.[0-9]+\.[0-9]+-[0-9]+\.1$ ]]
site=https://asikeida.github.io/kwin-patches-public
tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT
cd "$tmp"
export GNUPGHOME=$tmp
fetch() {
    curl -q --proto '=https' --proto-redir '=https' --retry 2 -fsSL --max-time 150 \
        "$site/$1?v=$version" --create-dirs -o "$1"
}
fetch repo-key.asc
cmp "$root/repo-key.asc" repo-key.asc
gpg --batch --dearmor -o trusted.gpg repo-key.asc
for file in SHA256SUMS repo/x86_64/kwin-dnd.db repo/x86_64/kwin-dnd.files \
    "repo/x86_64/kwin-deferred-raise-bin-$version-x86_64.pkg.tar.zst"; do
    fetch "$file"
    fetch "$file.sig"
    gpgv --keyring "$tmp/trusted.gpg" "$file.sig" "$file"
done
fetch version.txt
[[ $(cat version.txt) == "$version" ]]
sha256sum -c SHA256SUMS
