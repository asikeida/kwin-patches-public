#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-2.0-or-later
set -euo pipefail
cd "$(dirname "$0")/.."
source scripts/common.sh
version
[[ $(vercmp "$custom" "$base") == 1 ]]
[[ $(vercmp "$custom" "$ver-$((release+1))") == -1 ]]
scripts/install.sh --dry-run
scripts/rollback.sh --dry-run
# Exercise rejection paths without changing production artifacts.
tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT
cp -r scripts patches "$tmp/"
mkdir -p "$tmp/dist/$base"
cd "$tmp"
printf 'damaged' > "dist/$base/$pkg"
cp "$dist/SHA256SUMS" "dist/$base/"
if scripts/install.sh --dry-run > bad.log 2>&1; then exit 1; fi
grep -F 'FAILED' bad.log
if scripts/build.sh --bogus; then exit 1; fi
