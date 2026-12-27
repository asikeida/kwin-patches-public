# SPDX-License-Identifier: GPL-2.0-or-later
"""Compare permissions, capabilities, file types and symlink targets without extracting as root."""
import subprocess
import sys
import tarfile


def metadata(package):
    result = {}
    with subprocess.Popen(["zstd", "-dc", package], stdout=subprocess.PIPE) as proc:
        with tarfile.open(mode="r|", fileobj=proc.stdout) as archive:
            for item in archive:
                if not item.name.startswith("usr/") and item.name != "usr":
                    if item.name not in {".BUILDINFO", ".MTREE", ".PKGINFO"}:
                        raise ValueError(f"Unexpected member {item.name}")
                    continue
                if item.name in result:
                    raise ValueError(f"Duplicate member {item.name}")
                attrs = {k: v for k, v in item.pax_headers.items() if ".xattr." in k}
                result[item.name] = (item.uid, item.gid, item.mode, item.type, item.linkname, attrs)
        if proc.wait() != 0:
            raise ValueError("zstd decompression failed")
    return result


stock, built = map(metadata, sys.argv[1:])
changed = [path for path in stock.keys() | built.keys() if stock.get(path) != built.get(path)]
if changed:
    sys.exit(f"Archive metadata changed: {changed[:12]}")
print(f"Verified permissions, symlinks and extended attributes for {len(stock)} package entries")
