#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-2.0-or-later
# Only run in the main-only pacman-signing environment on a fresh runner.
set -euo pipefail
set +x
key=${PACMAN_SIGNING_SUBKEY:?Missing signing subkey}
unset PACMAN_SIGNING_SUBKEY
root=$(cd "$(dirname "$0")" && pwd)
site=$(realpath "$1")
version=$2
[[ $version =~ ^[0-9]+\.[0-9]+\.[0-9]+-[0-9]+\.1$ ]]
export GNUPGHOME
GNUPGHOME=$(mktemp -d)
trap 'gpgconf --kill gpg-agent || true; rm -rf -- "$GNUPGHOME"' EXIT
primary=$(cat "$root/fingerprint")
[[ $primary =~ ^[0-9A-F]{40}$ ]]
gpg --batch --import "$root/repo-key.asc"
printf '%s' "$key" | base64 --decode | gpg --batch --import
unset key
gpg --batch --with-colons --list-secret-keys "$primary" > "$GNUPGHOME/list"
# Require a dummy primary key and one usable signing subkey.
awk -F: '$1=="sec" && $15=="#" {dummy++}
         $1=="ssb" && $15=="+" && $12~/s/ {sign++}
         END {exit !(dummy==1 && sign==1)}' "$GNUPGHOME/list"
cd "$site"
if [[ -n $(find . ! -type d ! -type f -print -quit) ]]; then exit 1; fi
cp "$root/repo-key.asc" .
printf '%s\n' "$version" > version.txt
sed -e "s/@VERSION@/$version/g" -e "s/@PRIMARY@/$primary/g" "$root/index.html" > index.html
files=(repo/x86_64/kwin-deferred-raise-bin-"$version"-x86_64.pkg.tar.zst repo/x86_64/kwin-dnd.db repo/x86_64/kwin-dnd.files)
sha256sum "${files[@]}" version.txt repo-key.asc > SHA256SUMS
for file in "${files[@]}" SHA256SUMS; do
    gpg --batch --local-user "$primary" --output "$file.sig" --detach-sign "$file"
    gpg --batch --verify "$file.sig" "$file"
done
sha256sum -c SHA256SUMS
