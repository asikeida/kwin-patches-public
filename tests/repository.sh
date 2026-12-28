#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-2.0-or-later
set -euo pipefail
cd "$(dirname "$0")/.."
temp=$(mktemp -d)
trap 'rm -rf -- "$temp"' EXIT
key=pacman/repo-key.asc
gpg --homedir "$temp" --batch --show-keys --with-colons "$key" > "$temp/key"
[[ $(awk -F: '$1=="pub" {n++} END {print n}' "$temp/key") == 1 ]]
[[ $(awk -F: '$1=="fpr" && !n++ {print $10}' "$temp/key") == "$(cat pacman/fingerprint)" ]]
grep -Fq "$(cat pacman/fingerprint)" docs/pacman.md
grep -Fq "$(sha256sum "$key" | cut -d' ' -f1)" docs/pacman.md
awk -F: -v limit="$(($(date +%s) + 30*86400))" '$1=="sub" && $12~/s/ && $7>limit {ok=1} END {exit !ok}' "$temp/key" ||
    { echo 'Rotate the repository signing subkey before expiry.' >&2; exit 1; }
script="$PWD/archlinux/metadata.py"
cd "$temp"
cat > stock.info <<'INFO'
pkgname = kwin
pkgver = 6.10.2-10.1
arch = x86_64
depend = qt6-base
group = plasma
INFO
python3 "$script" 6.10.2 10.1 --repository > PKGBUILD
grep -Fxq 'pkgname=kwin-deferred-raise-bin' PKGBUILD
grep -Fxq 'pkgrel=10.1' PKGBUILD
grep -Fxq 'provides=(kwin=6.10.2-10.1)' PKGBUILD
grep -Fxq 'conflicts=(kwin)' PKGBUILD
if grep -Eq '^(groups|replaces)=' PKGBUILD; then exit 1; fi
echo 'provides = new-upstream-name' >> stock.info
if python3 "$script" 6.10.2 10.1 --repository >/dev/null 2>&1; then exit 1; fi
echo "Repository key and metadata checks passed"
