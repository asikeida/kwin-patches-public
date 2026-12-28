#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-2.0-or-later
# A failed deployment must be retryable even if the Release already exists.
set -euo pipefail
root=$(cd "$(dirname "$0")" && pwd)
tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT
cd "$tmp"
export GNUPGHOME=$tmp
site=https://asikeida.github.io/kwin-patches-public
for name in SHA256SUMS SHA256SUMS.sig version.txt; do
    curl -qfsS --max-time 30 --retry 2 "$site/$name" -o "$name"
done
gpg --batch --dearmor -o trusted.gpg "$root/repo-key.asc"
gpgv --keyring "$tmp/trusted.gpg" SHA256SUMS.sig SHA256SUMS
grep '  version.txt$' SHA256SUMS | sha256sum -c -
[[ $(cat version.txt) == "$1" ]]
