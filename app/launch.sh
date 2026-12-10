#!/bin/sh
# Starts SuperTux in its own mount namespace. Extra arguments go to supertux2.
#
# As root (Gizlet OS that runs apps as root), the session loop-mounts the
# package's runtime.sqfs itself. Without root, Gizlet OS has already mounted
# that image at GIZLET_ROOTFS and runs this as the app's own user, so the
# session builds the same tree as root of an unprivileged user namespace.
set -eu

app_dir=$(CDPATH='' cd -- "$(dirname -- "$0")/.." && pwd)
save_dir=${GIZLET_SAVE_DIR:?Start SuperTux through Gizlet}
mkdir -p "$save_dir"

# Resolves the controls in this process, outside any user namespace, so that a
# non-root gizlet CLI forwards the request to Gizlet OS as the app's user.
gizlet_cli=/usr/bin/gizlet
if [ ! -x "$gizlet_cli" ]; then
    gizlet_cli=$(command -v gizlet 2>/dev/null || true)
fi
SUPERTUX_INPUT=
if [ -n "$gizlet_cli" ] && [ -x "$gizlet_cli" ]; then
    if out=$("$gizlet_cli" input resolve --sh 2>/dev/null); then
        SUPERTUX_INPUT=$out
    fi
fi
export SUPERTUX_INPUT

if [ "$(id -u)" -eq 0 ]; then
    session=$(mktemp -d /run/gizlet-supertux.XXXXXX)
    trap 'rmdir "$session" 2>/dev/null || true' EXIT
    unshare --mount --propagation private -- \
        /bin/sh "$app_dir/bin/session" image "$app_dir" "$session" "$save_dir" "$@" &
elif [ -n "${GIZLET_ROOTFS:-}" ]; then
    if [ ! -d "$GIZLET_ROOTFS" ]; then
        printf 'SuperTux: GIZLET_ROOTFS is not a directory: %s\n' "$GIZLET_ROOTFS" >&2
        exit 1
    fi
    unshare --user --map-root-user --mount --propagation private --pid --fork --kill-child -- \
        /bin/sh "$app_dir/bin/session" rootfs "$app_dir" "$GIZLET_ROOTFS" "$save_dir" "$@" &
else
    echo 'SuperTux needs root or a Gizlet OS that mounts its runtime (GIZLET_ROOTFS). Start it from the Gizlet Launcher.' >&2
    exit 1
fi
game_pid=$!
trap 'kill -TERM "$game_pid" 2>/dev/null || true; wait "$game_pid" || true; exit 143' TERM INT
wait "$game_pid"
