#!/bin/sh
set -eu

app_dir=$(CDPATH='' cd -- "$(dirname -- "$0")" && pwd)
input_sh="$app_dir/input.sh"
session_sh="$app_dir/session"

tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT

pass_count=0
fail() {
    printf 'FAIL: %s\n' "$1" >&2
    exit 1
}

assert_eq() {
    name=$1
    expected=$2
    actual=$3
    if [ "$expected" != "$actual" ]; then
        printf 'FAIL: %s\n  expected: %s\n  actual:   %s\n' "$name" "$expected" "$actual" >&2
        exit 1
    fi
    pass_count=$((pass_count + 1))
}

assert_contains() {
    name=$1
    needle=$2
    file=$3
    if ! grep -Fq -- "$needle" "$file"; then
        printf 'FAIL: %s\n  missing: %s\n  in file: %s\n' "$name" "$needle" "$file" >&2
        cat "$file" >&2
        exit 1
    fi
    pass_count=$((pass_count + 1))
}

assert_not_contains() {
    name=$1
    needle=$2
    file=$3
    if grep -Fq -- "$needle" "$file"; then
        printf 'FAIL: %s\n  unexpected: %s\n  in file: %s\n' "$name" "$needle" "$file" >&2
        cat "$file" >&2
        exit 1
    fi
    pass_count=$((pass_count + 1))
}

assert_keymap_entry() {
    name=$1
    key=$2
    control=$3
    file=$4
    if ! awk -v want_key="$key" -v want_ctl="$control" '
        /\(key / {
            line = $0
            sub(/^.*\(key[ \t]+/, "", line)
            sub(/\).*$/, "", line)
            last_key = line
        }
        /\(control "/ {
            line = $0
            sub(/^.*\(control[ \t]+"/, "", line)
            sub(/".*$/, "", line)
            if (line == want_ctl && last_key == want_key) found = 1
        }
        END { exit(found ? 0 : 1) }
    ' "$file"; then
        printf 'FAIL: %s (expected key=%s control="%s")\n' "$name" "$key" "$control" >&2
        cat "$file" >&2
        exit 1
    fi
    pass_count=$((pass_count + 1))
}

default_resolved='GIZLET_INPUT_VERSION=1
GIZLET_INPUT_FROM_FILE=0
GIZLET_SWAP_AB_RESOLVED=0
GIZLET_GAMEPAD_UP=dpad_up
GIZLET_GAMEPAD_DOWN=dpad_down
GIZLET_GAMEPAD_LEFT=dpad_left
GIZLET_GAMEPAD_RIGHT=dpad_right
GIZLET_GAMEPAD_A=east
GIZLET_GAMEPAD_B=south
GIZLET_GAMEPAD_X=north
GIZLET_GAMEPAD_Y=west
GIZLET_GAMEPAD_L1=left_shoulder
GIZLET_GAMEPAD_R1=right_shoulder
GIZLET_GAMEPAD_L2=left_trigger
GIZLET_GAMEPAD_R2=right_trigger
GIZLET_GAMEPAD_SELECT=back
GIZLET_GAMEPAD_START=start
GIZLET_GAMEPAD_L3=left_stick
GIZLET_GAMEPAD_R3=right_stick
GIZLET_KEYBOARD_UP=ArrowUp,KeyW
GIZLET_KEYBOARD_DOWN=ArrowDown,KeyS
GIZLET_KEYBOARD_LEFT=ArrowLeft,KeyA
GIZLET_KEYBOARD_RIGHT=ArrowRight,KeyD
GIZLET_KEYBOARD_A=Space,Enter,KeyK
GIZLET_KEYBOARD_B=Backspace,KeyJ
GIZLET_KEYBOARD_X=KeyI
GIZLET_KEYBOARD_Y=KeyU
GIZLET_KEYBOARD_L1=KeyQ
GIZLET_KEYBOARD_R1=KeyE
GIZLET_KEYBOARD_L2=KeyZ
GIZLET_KEYBOARD_R2=KeyC
GIZLET_KEYBOARD_SELECT=KeyO
GIZLET_KEYBOARD_START=KeyP
GIZLET_KEYBOARD_L3=
GIZLET_KEYBOARD_R3=
GIZLET_KEYBOARD_LEFT_STICK_UP=
GIZLET_KEYBOARD_LEFT_STICK_DOWN=
GIZLET_KEYBOARD_LEFT_STICK_LEFT=
GIZLET_KEYBOARD_LEFT_STICK_RIGHT=
GIZLET_KEYBOARD_RIGHT_STICK_UP=KeyR
GIZLET_KEYBOARD_RIGHT_STICK_DOWN=KeyF
GIZLET_KEYBOARD_RIGHT_STICK_LEFT=
GIZLET_KEYBOARD_RIGHT_STICK_RIGHT=
GIZLET_DEADZONE_LEFT=0.2
GIZLET_DEADZONE_RIGHT=0.18'

swapped_resolved=$(printf '%s\n' "$default_resolved" | sed \
    -e 's/^GIZLET_SWAP_AB_RESOLVED=0$/GIZLET_SWAP_AB_RESOLVED=1/' \
    -e 's/^GIZLET_GAMEPAD_A=east$/GIZLET_GAMEPAD_A=south/' \
    -e 's/^GIZLET_GAMEPAD_B=south$/GIZLET_GAMEPAD_B=east/')

remapped_resolved='GIZLET_INPUT_VERSION=1
GIZLET_INPUT_FROM_FILE=1
GIZLET_SWAP_AB_RESOLVED=0
GIZLET_GAMEPAD_UP=dpad_down
GIZLET_GAMEPAD_DOWN=dpad_up
GIZLET_GAMEPAD_LEFT=dpad_left,dpad_left
GIZLET_GAMEPAD_RIGHT=bogus,dpad_right
GIZLET_GAMEPAD_A=north,east
GIZLET_GAMEPAD_B=west
GIZLET_GAMEPAD_X=south
GIZLET_GAMEPAD_Y=right_trigger
GIZLET_GAMEPAD_L1=left_trigger
GIZLET_GAMEPAD_R1=left_stick
GIZLET_GAMEPAD_L2=left_shoulder
GIZLET_GAMEPAD_R2=right_shoulder
GIZLET_GAMEPAD_SELECT=
GIZLET_GAMEPAD_START=right_stick
GIZLET_GAMEPAD_L3=
GIZLET_GAMEPAD_R3=
GIZLET_KEYBOARD_UP=
GIZLET_KEYBOARD_DOWN=KeyS
GIZLET_KEYBOARD_LEFT=KeyA
GIZLET_KEYBOARD_RIGHT=KeyD
GIZLET_KEYBOARD_A=KeyS,KeyZ
GIZLET_KEYBOARD_B=KeyJ
GIZLET_KEYBOARD_X=
GIZLET_KEYBOARD_Y=KeyX
GIZLET_KEYBOARD_L1=
GIZLET_KEYBOARD_R1=BracketRight
GIZLET_KEYBOARD_SELECT=
GIZLET_KEYBOARD_START=KeyP
GIZLET_KEYBOARD_LEFT_STICK_UP=KeyW
GIZLET_KEYBOARD_LEFT_STICK_DOWN=
GIZLET_KEYBOARD_LEFT_STICK_LEFT=
GIZLET_KEYBOARD_LEFT_STICK_RIGHT=
GIZLET_KEYBOARD_RIGHT_STICK_UP=KeyI
GIZLET_KEYBOARD_RIGHT_STICK_DOWN=KeyK
GIZLET_KEYBOARD_RIGHT_STICK_LEFT=BracketLeft
GIZLET_KEYBOARD_RIGHT_STICK_RIGHT=
GIZLET_DEADZONE_LEFT=0.35
GIZLET_DEADZONE_RIGHT=0.25'

# 1. No direct GIZLET_SWAP_AB read in launcher scripts.
for script in "$app_dir/launch.sh" "$session_sh" "$input_sh"; do
    assert_not_contains "no GIZLET_SWAP_AB in $(basename "$script")" 'GIZLET_SWAP_AB' "$script"
done

# 2. Gamepad SDL_GAMECONTROLLERCONFIG generation (canonical Xbox 360 + legacy r36s_Gamepad fallback).
expected_default='030081b85e0400008e02000010010000,Microsoft X-Box 360 pad,a:b1,b:b0,x:b3,back:b6,start:b7,leftshoulder:b4,rightshoulder:b5,dpup:h0.1,dpdown:h0.4,dpleft:h0.8,dpright:h0.2,leftx:a0,lefty:a1,rightx:a3,righty:a4,platform:Linux,
030000005e0400008e02000010010000,Microsoft X-Box 360 pad,a:b1,b:b0,x:b3,back:b6,start:b7,leftshoulder:b4,rightshoulder:b5,dpup:h0.1,dpdown:h0.4,dpleft:h0.8,dpright:h0.2,leftx:a0,lefty:a1,rightx:a3,righty:a4,platform:Linux,
19000000010000008811000088010000,r36s_Gamepad,a:b1,b:b0,x:b3,back:b8,start:b9,leftshoulder:b4,rightshoulder:b5,dpup:b13,dpdown:b14,dpleft:b15,dpright:b16,leftx:a0,lefty:a1,rightx:a2,righty:a3,platform:Linux,'
expected_swapped='030081b85e0400008e02000010010000,Microsoft X-Box 360 pad,a:b0,b:b1,x:b3,back:b6,start:b7,leftshoulder:b4,rightshoulder:b5,dpup:h0.1,dpdown:h0.4,dpleft:h0.8,dpright:h0.2,leftx:a0,lefty:a1,rightx:a3,righty:a4,platform:Linux,
030000005e0400008e02000010010000,Microsoft X-Box 360 pad,a:b0,b:b1,x:b3,back:b6,start:b7,leftshoulder:b4,rightshoulder:b5,dpup:h0.1,dpdown:h0.4,dpleft:h0.8,dpright:h0.2,leftx:a0,lefty:a1,rightx:a3,righty:a4,platform:Linux,
19000000010000008811000088010000,r36s_Gamepad,a:b0,b:b1,x:b3,back:b8,start:b9,leftshoulder:b4,rightshoulder:b5,dpup:b13,dpdown:b14,dpleft:b15,dpright:b16,leftx:a0,lefty:a1,rightx:a2,righty:a3,platform:Linux,'
expected_remapped='030081b85e0400008e02000010010000,Microsoft X-Box 360 pad,a:b2,a:b1,b:b3,x:a5,start:b10,leftshoulder:a2,rightshoulder:b9,dpup:h0.4,dpdown:h0.1,dpleft:h0.8,dpright:h0.2,leftx:a0,lefty:a1,rightx:a3,righty:a4,platform:Linux,
030000005e0400008e02000010010000,Microsoft X-Box 360 pad,a:b2,a:b1,b:b3,x:a5,start:b10,leftshoulder:a2,rightshoulder:b9,dpup:h0.4,dpdown:h0.1,dpleft:h0.8,dpright:h0.2,leftx:a0,lefty:a1,rightx:a3,righty:a4,platform:Linux,
19000000010000008811000088010000,r36s_Gamepad,a:b2,a:b1,b:b3,x:b7,start:b12,leftshoulder:b6,rightshoulder:b11,dpup:b14,dpdown:b13,dpleft:b15,dpright:b16,leftx:a0,lefty:a1,rightx:a2,righty:a3,platform:Linux,'

actual=$(printf '%s\n' "$default_resolved" | sh "$input_sh" gamepad)
assert_eq "gamepad default" "$expected_default" "$actual"

actual=$(printf '%s\n' "$swapped_resolved" | sh "$input_sh" gamepad)
assert_eq "gamepad swapped A/B" "$expected_swapped" "$actual"

actual=$(printf '%s\n' "$remapped_resolved" | sh "$input_sh" gamepad)
assert_eq "gamepad remapped + multi + unbound" "$expected_remapped" "$actual"

actual=$(printf '' | sh "$input_sh" gamepad)
assert_eq "gamepad empty fallback" "$expected_default" "$actual"

# 3. Keyboard config creation (fresh profile, default mapping).
fresh_cfg="$tmp/fresh/config"
printf '%s\n' "$default_resolved" | sh "$input_sh" keyboard "$fresh_cfg"
assert_contains "fresh root" '(supertux-config' "$fresh_cfg"
assert_contains "fresh version" '(version 1)' "$fresh_cfg"
assert_keymap_entry "fresh up" 82 "up" "$fresh_cfg"
assert_keymap_entry "fresh down" 81 "down" "$fresh_cfg"
assert_keymap_entry "fresh left" 80 "left" "$fresh_cfg"
assert_keymap_entry "fresh right" 79 "right" "$fresh_cfg"
assert_keymap_entry "fresh jump" 44 "jump" "$fresh_cfg"
assert_keymap_entry "fresh action" 24 "action" "$fresh_cfg"
assert_keymap_entry "fresh item" 18 "item" "$fresh_cfg"
assert_keymap_entry "fresh peek-left" 20 "peek-left" "$fresh_cfg"
assert_keymap_entry "fresh peek-right" 8 "peek-right" "$fresh_cfg"
assert_keymap_entry "fresh peek-up" 21 "peek-up" "$fresh_cfg"
assert_keymap_entry "fresh peek-down" 9 "peek-down" "$fresh_cfg"

# 4. Keyboard config remapping, stick fallback, conflict avoidance, and explicit unbind.
remapped_cfg="$tmp/remapped/config"
printf '%s\n' "$remapped_resolved" | sh "$input_sh" keyboard "$remapped_cfg"
assert_keymap_entry "remapped up via left_stick fallback" 26 "up" "$remapped_cfg"
assert_keymap_entry "remapped down" 22 "down" "$remapped_cfg"
assert_keymap_entry "remapped left" 4 "left" "$remapped_cfg"
assert_keymap_entry "remapped right" 7 "right" "$remapped_cfg"
assert_keymap_entry "remapped jump avoids KeyS conflict -> KeyZ" 29 "jump" "$remapped_cfg"
assert_keymap_entry "remapped action" 27 "action" "$remapped_cfg"
assert_keymap_entry "remapped unbound item -> 0" 0 "item" "$remapped_cfg"
assert_keymap_entry "remapped peek-left via right_stick_left fallback" 47 "peek-left" "$remapped_cfg"
assert_keymap_entry "remapped peek-right" 48 "peek-right" "$remapped_cfg"
assert_keymap_entry "remapped peek-up" 12 "peek-up" "$remapped_cfg"
assert_keymap_entry "remapped peek-down" 14 "peek-down" "$remapped_cfg"

# 5. Keyboard config updates existing SuperTux config without losing unrelated settings.
existing_cfg="$tmp/existing/config"
mkdir -p "$(dirname "$existing_cfg")"
cat > "$existing_cfg" <<'EOF'
(supertux-config
  (profile 2)
  (audio
    (sound_volume 75)
  )
  (editor
    (last_edited_level "foo (control); \"bar\"")
  )
  (control
    (keymap
      (version 0)
      (jump-with-up #t)
      (map
        (key 44)
        (control "jump")
      )
      (map
        (key 53)
        (control "console")
      )
      (map
        (key 26)
        (control "1:up")
      )
    )
    (joystick
      (use-game-controller #t)
      (dead-zone 8000)
    )
    (ignore_joystick_axis #f)
  )
)
EOF
printf '%s\n' "$remapped_resolved" | sh "$input_sh" keyboard "$existing_cfg"
assert_contains "existing preserves profile" '(profile 2)' "$existing_cfg"
assert_contains "existing preserves audio" '(sound_volume 75)' "$existing_cfg"
assert_contains "existing preserves tricky string" '(last_edited_level "foo (control); \"bar\"")' "$existing_cfg"
assert_contains "existing upgrades keymap version" '(version 1)' "$existing_cfg"
assert_not_contains "existing drops old version 0" '(version 0)' "$existing_cfg"
assert_contains "existing preserves jump-with-up" '(jump-with-up #t)' "$existing_cfg"
assert_keymap_entry "existing preserves console" 53 "console" "$existing_cfg"
assert_keymap_entry "existing preserves player-2 binding" 26 "1:up" "$existing_cfg"
assert_contains "existing preserves joystick section" '(use-game-controller #t)' "$existing_cfg"
assert_keymap_entry "existing updates jump" 29 "jump" "$existing_cfg"
assert_not_contains "existing replaces old jump key" '(key 44)' "$existing_cfg"

# 6. Existing config with (control ...) but no (keymap ...).
no_km_cfg="$tmp/no_km/config"
mkdir -p "$(dirname "$no_km_cfg")"
cat > "$no_km_cfg" <<'EOF'
(supertux-config
  (control
    (ignore_joystick_axis #t)
  )
)
EOF
printf '%s\n' "$default_resolved" | sh "$input_sh" keyboard "$no_km_cfg"
assert_contains "no-keymap preserves ignore_joystick_axis" '(ignore_joystick_axis #t)' "$no_km_cfg"
assert_keymap_entry "no-keymap inserts jump" 44 "jump" "$no_km_cfg"

# 7. Existing config without (control ...).
no_ctrl_cfg="$tmp/no_ctrl/config"
mkdir -p "$(dirname "$no_ctrl_cfg")"
cat > "$no_ctrl_cfg" <<'EOF'
(supertux-config
  (profile 3)
)
EOF
printf '%s\n' "$default_resolved" | sh "$input_sh" keyboard "$no_ctrl_cfg"
assert_contains "no-control preserves profile" '(profile 3)' "$no_ctrl_cfg"
assert_keymap_entry "no-control inserts action" 24 "action" "$no_ctrl_cfg"

# 8. Compact single-line and empty (keymap) configs update cleanly.
compact_cfg="$tmp/compact/config"
mkdir -p "$(dirname "$compact_cfg")"
printf '(supertux-config(control(keymap(version 1)(map(key 44)(control "jump"))(map(key 53)(control "console")))))\n' > "$compact_cfg"
printf '%s\n' "$remapped_resolved" | sh "$input_sh" keyboard "$compact_cfg"
assert_keymap_entry "compact updates jump" 29 "jump" "$compact_cfg"
assert_keymap_entry "compact preserves console" 53 "console" "$compact_cfg"

empty_km_cfg="$tmp/empty_km/config"
mkdir -p "$(dirname "$empty_km_cfg")"
printf '(supertux-config (control (keymap)))\n' > "$empty_km_cfg"
printf '%s\n' "$default_resolved" | sh "$input_sh" keyboard "$empty_km_cfg"
assert_keymap_entry "empty keymap inserts jump" 44 "jump" "$empty_km_cfg"

# 9. Unrecognized config file is preserved untouched.
bad_cfg="$tmp/bad/config"
mkdir -p "$(dirname "$bad_cfg")"
printf 'not a supertux config\n' > "$bad_cfg"
printf '%s\n' "$default_resolved" | sh "$input_sh" keyboard "$bad_cfg" 2>"$tmp/bad.err"
assert_eq "unrecognized config preserved" 'not a supertux config' "$(cat "$bad_cfg")"
assert_contains "unrecognized config warns" 'Warning:' "$tmp/bad.err"

# 10. End-to-end app/launch.sh + app/session test with mock gizlet, id,
#     unshare, mktemp, mount and env, as root (the package mounts
#     runtime.sqfs) and as a user with GIZLET_ROOTFS (user namespace).
if [ ! -x /usr/bin/gizlet ]; then
    mock_bin="$tmp/mock-bin"
    mkdir -p "$mock_bin" "$tmp/runtime/lib"
    cat > "$tmp/runtime/lib/ld-linux-aarch64.so.1" <<'EOF'
#!/bin/sh
exit 0
EOF
    chmod 755 "$tmp/runtime/lib/ld-linux-aarch64.so.1"

    cat > "$mock_bin/mount" <<'EOF'
#!/bin/sh
printf '%s\n' "$*" >> "$TEST_MOUNT_OUT"
exit 0
EOF
    cat > "$mock_bin/env" <<'EOF'
#!/bin/sh
printf '%s\n' "$@" > "$TEST_ENV_OUT"
exit 0
EOF
    cat > "$mock_bin/gizlet" <<'EOF'
#!/bin/sh
if [ "${1:-}" = input ] && [ "${2:-}" = resolve ] && [ "${3:-}" = --sh ]; then
    if [ "${TEST_GIZLET_FAIL:-0}" = 1 ]; then
        exit 2
    fi
    cat "$TEST_GIZLET_OUT"
    exit 0
fi
exit 2
EOF
    cat > "$mock_bin/id" <<'EOF'
#!/bin/sh
echo "$TEST_UID"
EOF
    cat > "$mock_bin/mktemp" <<'EOF'
#!/bin/sh
case $* in
    "-d /run/gizlet-supertux.XXXXXX") echo "$TEST_ROOT" ;;
    *) exec /usr/bin/mktemp "$@" ;;
esac
EOF
    cat > "$mock_bin/unshare" <<'EOF'
#!/bin/sh
options=
while [ "$1" != -- ]; do
    options="$options $1"
    shift
done
shift
printf '%s\n' "${options# }" > "$TEST_UNSHARE_OUT"
exec "$@"
EOF
    chmod 755 "$mock_bin/mount" "$mock_bin/env" "$mock_bin/gizlet" \
        "$mock_bin/id" "$mock_bin/mktemp" "$mock_bin/unshare"

    # Runs the launcher as user $1 with GIZLET_ROOTFS $2 (empty: unset).
    run_launch() {
        uid=$1
        rootfs=$2
        mkdir -p "$case_dir/app/bin" "$root_dir/dev" "$root_dir/proc" "$root_dir/tmp" "$root_dir/run" \
            "$root_dir/sys" "$root_dir/save" "$root_dir/etc" "$save_dir"
        cp "$app_dir/launch.sh" "$session_sh" "$input_sh" "$case_dir/app/bin/"
        : > "$case_dir/mount.out"
        # Pass GIZLET_SWAP_AB=1 to prove the launcher does not read it directly
        # and strictly follows `gizlet input resolve --sh`.
        if [ -n "$rootfs" ]; then
            set -- /usr/bin/env GIZLET_ROOTFS="$rootfs"
        else
            set -- /usr/bin/env -u GIZLET_ROOTFS
        fi
        PATH="$mock_bin:$PATH" \
        GIZLET_SWAP_AB=1 \
        GIZLET_SAVE_DIR="$save_dir" \
        GIZLET_RUNNING_RUNTIME="$tmp/runtime" \
        TEST_UID="$uid" \
        TEST_ROOT="$root_dir" \
        TEST_GIZLET_OUT="$case_dir/gizlet.out" \
        TEST_GIZLET_FAIL="$fail_cli" \
        TEST_ENV_OUT="$case_dir/env.out" \
        TEST_MOUNT_OUT="$case_dir/mount.out" \
        TEST_UNSHARE_OUT="$case_dir/unshare.out" \
            "$@" /bin/sh "$case_dir/app/bin/launch.sh"
    }

    run_session_case() {
        case_name=$1
        fixture=$2
        fail_cli=$3
        expected_gp=$4
        expected_jump_key=$5
        uid=$6

        case_dir="$tmp/e2e-$case_name-$uid"
        root_dir="$case_dir/root"
        save_dir="$case_dir/save"
        mkdir -p "$case_dir"
        printf '%s\n' "$fixture" > "$case_dir/gizlet.out"
        rootfs=
        [ "$uid" -eq 0 ] || rootfs=$root_dir
        run_launch "$uid" "$rootfs"

        actual_gp=$(awk '/^SDL_GAMECONTROLLERCONFIG=/{sub(/^[^=]*=/, ""); p=1} p{if ($0 == "chroot") exit; print}' "$case_dir/env.out")
        assert_eq "session $case_name gamepad as $uid" "$expected_gp" "$actual_gp"
        assert_keymap_entry "session $case_name jump as $uid" "$expected_jump_key" "jump" "$save_dir/config"
    }

    for uid in 0 20000; do
        run_session_case default "$default_resolved" 0 "$expected_default" 44 "$uid"
        run_session_case swapped "$swapped_resolved" 0 "$expected_swapped" 44 "$uid"
        run_session_case remapped "$remapped_resolved" 0 "$expected_remapped" 29 "$uid"
        run_session_case fallback "" 1 "$expected_default" 44 "$uid"
    done

    # As root: today's private mount namespace, loop mount and plain binds.
    case_dir="$tmp/e2e-default-0"
    root_dir="$case_dir/root"
    assert_eq "root unshare" '--mount --propagation private' "$(cat "$case_dir/unshare.out")"
    assert_contains "root mounts the image" "-t squashfs -o loop,ro,nodev,nosuid $case_dir/app/runtime.sqfs $root_dir" "$case_dir/mount.out"
    assert_contains "root mounts proc" "-t proc -o nosuid,nodev,noexec proc $root_dir/proc" "$case_dir/mount.out"
    assert_contains "root binds /sys" "--bind /sys $root_dir/sys" "$case_dir/mount.out"
    assert_contains "root keeps runtime flags" "-o remount,bind,ro,nosuid,nodev $root_dir/run/gizlet-runtime" "$case_dir/mount.out"
    assert_not_contains "root does not bind recursively" '--rbind' "$case_dir/mount.out"
    assert_contains "root sets ALSA_CONFIG_DIR" 'ALSA_CONFIG_DIR=/run/gizlet-runtime/share/alsa' "$case_dir/env.out"
    assert_contains "root sets ALSA_CONFIG_PATH" 'ALSA_CONFIG_PATH=/run/gizlet-runtime/share/alsa/alsa.conf' "$case_dir/env.out"
    assert_contains "root sets PIPEWIRE_RUNTIME_DIR" 'PIPEWIRE_RUNTIME_DIR=/run/pipewire' "$case_dir/env.out"
    assert_contains "root sets PIPEWIRE_CONFIG_DIR" 'PIPEWIRE_CONFIG_DIR=/run/gizlet-runtime/share/pipewire' "$case_dir/env.out"
    assert_contains "root sets PIPEWIRE_MODULE_DIR" 'PIPEWIRE_MODULE_DIR=/run/gizlet-runtime/lib/pipewire-0.3' "$case_dir/env.out"
    assert_contains "root sets SPA_PLUGIN_DIR" 'SPA_PLUGIN_DIR=/run/gizlet-runtime/lib/spa-0.2' "$case_dir/env.out"
    if [ -d /run/pipewire ]; then
        assert_contains "root binds /run/pipewire" "--bind /run/pipewire $root_dir/run/pipewire" "$case_dir/mount.out"
        assert_contains "root remounts /run/pipewire ro" \
            "-o remount,bind,ro,nosuid,nodev,noexec $root_dir/run/pipewire" "$case_dir/mount.out"
    else
        assert_not_contains "root skips missing /run/pipewire" '/run/pipewire' "$case_dir/mount.out"
    fi

    # Without root: a user namespace, GIZLET_ROOTFS bound recursively, and
    # recursive remounts that only add flags to every submount.
    case_dir="$tmp/e2e-default-20000"
    root_dir="$case_dir/root"
    assert_eq "user unshare" '--user --map-root-user --mount --propagation private --pid --fork --kill-child' \
        "$(cat "$case_dir/unshare.out")"
    assert_contains "user binds GIZLET_ROOTFS" "--rbind $root_dir $root_dir" "$case_dir/mount.out"
    assert_not_contains "user does not loop-mount" 'squashfs' "$case_dir/mount.out"
    assert_contains "user binds /sys recursively" "--rbind /sys $root_dir/sys" "$case_dir/mount.out"
    assert_contains "user remounts /sys recursively" \
        "-o remount,bind,ro=recursive,nosuid=recursive,nodev=recursive,noexec=recursive $root_dir/sys" "$case_dir/mount.out"
    assert_contains "user remounts the runtime recursively" \
        "-o remount,bind,ro=recursive,nosuid=recursive,nodev=recursive $root_dir/run/gizlet-runtime" "$case_dir/mount.out"
    assert_contains "user binds the save directory" "--rbind $case_dir/save $root_dir/save" "$case_dir/mount.out"
    assert_contains "user sets ALSA_CONFIG_DIR" 'ALSA_CONFIG_DIR=/run/gizlet-runtime/share/alsa' "$case_dir/env.out"
    assert_contains "user sets ALSA_CONFIG_PATH" 'ALSA_CONFIG_PATH=/run/gizlet-runtime/share/alsa/alsa.conf' "$case_dir/env.out"
    assert_contains "user sets PIPEWIRE_RUNTIME_DIR" 'PIPEWIRE_RUNTIME_DIR=/run/pipewire' "$case_dir/env.out"
    assert_contains "user sets PIPEWIRE_CONFIG_DIR" 'PIPEWIRE_CONFIG_DIR=/run/gizlet-runtime/share/pipewire' "$case_dir/env.out"
    assert_contains "user sets PIPEWIRE_MODULE_DIR" 'PIPEWIRE_MODULE_DIR=/run/gizlet-runtime/lib/pipewire-0.3' "$case_dir/env.out"
    assert_contains "user sets SPA_PLUGIN_DIR" 'SPA_PLUGIN_DIR=/run/gizlet-runtime/lib/spa-0.2' "$case_dir/env.out"
    if [ -d /run/pipewire ]; then
        assert_contains "user binds /run/pipewire recursively" "--rbind /run/pipewire $root_dir/run/pipewire" "$case_dir/mount.out"
        assert_contains "user remounts /run/pipewire recursively" \
            "-o remount,bind,ro=recursive,nosuid=recursive,nodev=recursive,noexec=recursive $root_dir/run/pipewire" "$case_dir/mount.out"
    else
        assert_not_contains "user skips missing /run/pipewire" '/run/pipewire' "$case_dir/mount.out"
    fi

    # Without root and without GIZLET_ROOTFS: refused before any namespace.
    case_dir="$tmp/e2e-refused"
    root_dir="$case_dir/root"
    save_dir="$case_dir/save"
    fail_cli=0
    mkdir -p "$case_dir"
    printf '%s\n' "$default_resolved" > "$case_dir/gizlet.out"
    if run_launch 20000 '' 2>"$case_dir/err"; then
        fail "launcher starts without root or GIZLET_ROOTFS"
    fi
    assert_contains "refusal names GIZLET_ROOTFS" 'GIZLET_ROOTFS' "$case_dir/err"
    [ ! -e "$case_dir/unshare.out" ] || fail "refused launcher entered a namespace"
fi

printf 'PASS: %d assertions passed\n' "$pass_count"
