# SPDX-License-Identifier: GPL-2.0-or-later
"""Translate the Arch package metadata into a local PKGBUILD header."""
import shlex
import sys
from collections import defaultdict
from pathlib import Path

version, release = sys.argv[1:3]
repository = sys.argv[3:] == ["--repository"]
info = defaultdict(list)
for line in Path("stock.info").read_text().splitlines():
    key, sep, value = line.partition(" = ")
    if sep:
        info[key].append(value)
if info["pkgname"] != ["kwin"] or info["pkgver"] != [f"{version}-{release}"] or info["arch"] != ["x86_64"]:
    sys.exit("Unexpected stock package metadata")
if repository:
    if info["replaces"] or info["conflict"] or info["provides"]:
        sys.exit("Recheck upstream package relationships")
    info.update(pkgname=["kwin-deferred-raise-bin"],
                pkgdesc=["KWin Wayland compositor with deferred raising during drag and drop"],
                url=["https://github.com/asikeida/kwin-patches-public"],
                group=[], provides=[f"kwin={version}-{release}"], conflict=["kwin"])
else:
    release += ".1"
for key in ("pkgname", "pkgdesc", "url"):
    print(f"{key}={shlex.quote(info[key][0])}")
print(f"pkgver={version}\npkgrel={release}")
if "GPL-2.0-or-later" not in info["license"]:
    info["license"].append("GPL-2.0-or-later")
for key, field in (("arch", "arch"), ("license", "license"), ("group", "groups"),
                   ("depend", "depends"), ("optdepend", "optdepends"), ("provides", "provides"),
                   ("conflict", "conflicts"), ("replaces", "replaces"), ("backup", "backup")):
    if info[key]:
        print(f"{field}=({shlex.join(info[key])})")
