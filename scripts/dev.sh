#!/bin/sh
set -eu
cd "$(dirname "$0")/.."
project=$PWD
dist=${GIZLET_DIST:-"$project/dist"}
python=${PYTHON:-python3}
target=aarch64-unknown-linux-gnu

case ${1:-} in
    build) bazel build //game:supertux ;;
    test)
        sh -n app/launch.sh app/session app/input.sh app/input_test.sh
        sh app/input_test.sh
        bazel build //game:runtime //game:launcher
        ;;
    package)
        if [ "$#" -gt 2 ] || [ "${2:-$target}" != "$target" ]; then
            echo "This project packages $target." >&2
            exit 2
        fi
        bazel build //game:runtime //game:launcher
        mkdir -p "$dist"
        staging=$(mktemp -d)
        trap 'rm -rf "$staging"' EXIT
        mkdir -p "$staging/bin" "$staging/store"
        install -m 755 bazel-bin/game/launch app/launch.sh app/session app/input.sh "$staging/bin"
        install -m 644 bazel-bin/game/runtime.sqfs "$staging/runtime.sqfs"
        install -m 644 store/icon.png "$staging/store/icon.png"
        install -m 644 LICENSE NOTICE.md "$staging/"
        "$python" scripts/manifest.py "$staging/manifest.json"
        "$python" scripts/pack.py "$staging" "$dist"
        ;;
    smoke)
        # Starts the newest package in dist/ the way each Gizlet OS does and
        # runs `supertux2 --version` in the tree its launcher builds: as a user
        # with the image mounted at GIZLET_ROOTFS (no root), as root without
        # it, and as a user without it, which must be refused.
        if [ "$(uname -s)/$(uname -m)" != Linux/aarch64 ] || [ "$(id -u)" -eq 0 ]; then
            echo 'Run the smoke test on ARM64 Linux as a user who can sudo.' >&2
            exit 2
        fi
        package=$(ls -t "$dist"/io.gizlet.supertux-*-"$target"-lite.gzl | head -n 1)
        work=$(mktemp -d)
        rootfs=/run/gizlet-rootfs/io.gizlet.supertux
        trap 'sudo umount "$rootfs" 2>/dev/null || true; sudo rm -rf "$work"' EXIT
        "$python" -c 'import sys, zipfile; zipfile.ZipFile(sys.argv[1]).extractall(sys.argv[2])' \
            "$package" "$work/app"
        "$python" -c 'import json, sys; m = json.load(open(sys.argv[1])); assert m.get("rootfs") == "runtime.sqfs", m' \
            "$work/app/manifest.json"
        sudo mkdir -p "$rootfs"
        sudo mount -t squashfs -o loop,ro,nodev,nosuid "$work/app/runtime.sqfs" "$rootfs"
        # Stands in for Gizlet runtime 1 with the image's own loader.
        mkdir -p "$work/runtime/lib" "$work/save"
        cp -L "$rootfs/lib/ld-linux-aarch64.so.1" "$work/runtime/lib/"
        path=/usr/sbin:/usr/bin:/sbin:/bin
        env -i PATH="$path" GIZLET_ROOTFS="$rootfs" GIZLET_SAVE_DIR="$work/save/rootfs" \
            GIZLET_RUNNING_RUNTIME="$work/runtime" timeout 120 sh "$work/app/bin/launch.sh" --version \
            >"$work/rootfs.out"
        grep -q "^supertux2 v" "$work/rootfs.out" || { cat "$work/rootfs.out" >&2; exit 1; }
        sudo env -i PATH="$path" GIZLET_SAVE_DIR="$work/save/image" GIZLET_RUNNING_RUNTIME="$work/runtime" \
            timeout 120 sh "$work/app/bin/launch.sh" --version >"$work/image.out"
        grep -q "^supertux2 v" "$work/image.out" || { cat "$work/image.out" >&2; exit 1; }
        if env -i PATH="$path" GIZLET_SAVE_DIR="$work/save/refused" \
            sh "$work/app/bin/launch.sh" --version 2>"$work/refused.err"; then
            echo 'The launcher started without root or GIZLET_ROOTFS.' >&2
            exit 1
        fi
        grep -q GIZLET_ROOTFS "$work/refused.err"
        echo "Smoke test passed: $(grep "^supertux2 v" "$work/rootfs.out" | head -n 1)"
        ;;
    run)
        shift
        if [ "$(uname -s)/$(uname -m)" != Linux/aarch64 ]; then
            echo 'Run the game on ARM64 Linux or use an upstream desktop build.' >&2
            exit 2
        fi
        bazel build //game:supertux
        mkdir -p "$dist/local" "$dist/save"
        tar -xzf bazel-bin/game/supertux-aarch64-linux.tar.gz -C "$dist/local"
        exec "$dist/local/usr/games/supertux2" --datadir "$dist/local/usr/share/games/supertux2" \
            --userdir "$dist/save" --renderer sdl "$@"
        ;;
    *) echo "Usage: $0 run|build|test|package [TARGET]|smoke" >&2; exit 2 ;;
esac
