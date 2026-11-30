"""Collect the pinned source files for the binaries in the release."""

import hashlib
import json
import lzma
import re
import shutil
import tarfile
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path
from tempfile import TemporaryDirectory
from urllib.request import urlopen


def fields(index):
    for paragraph in index.split("\n\n"):
        record = {}
        for line in paragraph.splitlines():
            if line.startswith((" ", "\t")):
                record[key] += "\n" + line.strip()
            else:
                key, value = line.split(":", 1)
                record[key] = value.strip()
        if record:
            yield record


def read(url):
    with urlopen(url, timeout=90) as response:
        return response.read()


def fetch(url, checksum, destination):
    with urlopen(url, timeout=120) as response, destination.open("wb") as stream:
        shutil.copyfileobj(response, stream)
    with destination.open("rb") as stream:
        if hashlib.file_digest(stream, "sha256").hexdigest() != checksum:
            raise ValueError(f"Unexpected checksum for {destination.name}")


dist = Path("dist/sources")
dist.mkdir(parents=True, exist_ok=True)
lock = json.loads(Path("game/runtime.lock.json").read_text())
build_lock = json.loads(Path("game/packages.lock.json").read_text())
base = f"https://snapshot.debian.org/archive/debian/{lock['snapshot']}/"
suite = f"{base}dists/{lock['suite']}/main/"
runtime = {item["name"]: item["version"] for item in lock["packages"]}
runtime["libc6-dev"] = next(
    item["version"] for item in build_lock["packages"] if item["name"] == "libc6-dev"
)
binary_index = fields(lzma.decompress(read(suite + "binary-arm64/Packages.xz")).decode())
source_versions = set()
matched = set()
for entry in binary_index:
    package = entry["Package"]
    version = entry["Version"]
    if runtime.get(package) != version:
        continue
    matched.add(package)
    source, _, override = entry.get("Source", package).partition(" ")
    source_versions.add((source, override.strip("()") or version))
if missing := set(runtime) - matched:
    raise ValueError(f"Missing binary packages in the pinned index: {sorted(missing)}")

source_index = fields(lzma.decompress(read(suite + "source/Sources.xz")).decode())
downloads = {}
for entry in source_index:
    version = (entry["Package"], entry["Version"])
    if version not in source_versions:
        continue
    source_versions.remove(version)
    for line in entry["Checksums-Sha256"].splitlines():
        if line:
            checksum, _, filename = line.split()
            downloads[f"{entry['Directory']}/{filename}"] = checksum
if source_versions:
    raise ValueError(f"Missing sources in the pinned index: {sorted(source_versions)}")

with TemporaryDirectory() as temporary:
    directory = Path(temporary)
    with ThreadPoolExecutor(max_workers=8) as workers:
        for task in [
            workers.submit(fetch, base + path, checksum, directory / Path(path).name)
            for path, checksum in downloads.items()
        ]:
            task.result()
    with tarfile.open(dist / "debian-source.tar", "w") as archive:
        for path in sorted(directory.iterdir()):
            archive.add(path, arcname=path.name)

definition = Path("game/upstream.bzl").read_text()
name = re.search(r'SUPERTUX_ARCHIVE = "([^"]+)"', definition)[1]
url = re.search(r'"(https://github.com/SuperTux/supertux/releases/download/[^"]+)"', definition)[1]
checksum = re.search(r'"([0-9a-f]{64})"', definition)[1]
fetch(url + name, checksum, dist / name)
