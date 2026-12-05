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
    *) echo "Usage: $0 run|build|test|package [TARGET]" >&2; exit 2 ;;
esac
