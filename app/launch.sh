#!/bin/sh
set -eu

app_dir=$(CDPATH='' cd -- "$(dirname -- "$0")/.." && pwd)
save_dir=${GIZLET_SAVE_DIR:?Start SuperTux through Gizlet}
mkdir -p "$save_dir"
session=$(mktemp -d /run/gizlet-supertux.XXXXXX)
trap 'rmdir "$session" 2>/dev/null || true' EXIT

unshare --mount --propagation private -- \
    /bin/sh "$app_dir/bin/session" "$app_dir" "$session" "$save_dir" &
game_pid=$!
trap 'kill -TERM "$game_pid" 2>/dev/null || true; wait "$game_pid" || true; exit 143' TERM INT
wait "$game_pid"
