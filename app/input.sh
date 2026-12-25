#!/bin/sh
# Translates `gizlet input resolve --sh` output on stdin into:
#   gamepad             -> prints an SDL_GAMECONTROLLERCONFIG line for r36s_Gamepad
#   keyboard CONFIG     -> updates or creates the SuperTux (keymap ...) block in CONFIG
set -eu

mode=${1:-}

case "$mode" in
    gamepad)
        if [ "$#" -ne 1 ]; then
            printf 'Usage: %s gamepad\n' "$0" >&2
            exit 2
        fi
        exec awk '
BEGIN {
    # Canonical Gizlet OS Xbox 360 virtual gamepad (gizlet-inputd, 045e:028e v0x0110):
    vpos["south"]          = "b0"
    vpos["east"]           = "b1"
    vpos["north"]          = "b2"
    vpos["west"]           = "b3"
    vpos["left_shoulder"]  = "b4"
    vpos["right_shoulder"] = "b5"
    vpos["left_trigger"]   = "a2"
    vpos["right_trigger"]  = "a5"
    vpos["back"]           = "b6"
    vpos["start"]          = "b7"
    vpos["guide"]          = "b8"
    vpos["left_stick"]     = "b9"
    vpos["right_stick"]    = "b10"
    vpos["dpad_up"]        = "h0.1"
    vpos["dpad_down"]      = "h0.4"
    vpos["dpad_left"]      = "h0.8"
    vpos["dpad_right"]     = "h0.2"

    # Legacy R36S hardware evdev button numbering (fallback for pre-inputd OS):
    pos["south"]          = "b0"
    pos["east"]           = "b1"
    pos["north"]          = "b2"
    pos["west"]           = "b3"
    pos["left_shoulder"]  = "b4"
    pos["right_shoulder"] = "b5"
    pos["left_trigger"]   = "b6"
    pos["right_trigger"]  = "b7"
    pos["back"]           = "b8"
    pos["start"]          = "b9"
    pos["guide"]          = "b10"
    pos["left_stick"]     = "b11"
    pos["right_stick"]    = "b12"
    pos["dpad_up"]        = "b13"
    pos["dpad_down"]      = "b14"
    pos["dpad_left"]      = "b15"
    pos["dpad_right"]     = "b16"

    # SuperTux GameControllerManager binds SDL:
    #   a=JUMP/MENU_SELECT, b=MENU_BACK, x=ACTION (Gizlet Y),
    #   back=ITEM (Gizlet Select), start=START, shoulders=PEEK, dpad=movement.
    n = 0
    sdl[++n] = "a";             giz[n] = "GIZLET_GAMEPAD_A";      def[n] = "east"
    sdl[++n] = "b";             giz[n] = "GIZLET_GAMEPAD_B";      def[n] = "south"
    sdl[++n] = "x";             giz[n] = "GIZLET_GAMEPAD_Y";      def[n] = "west"
    sdl[++n] = "back";          giz[n] = "GIZLET_GAMEPAD_SELECT"; def[n] = "back"
    sdl[++n] = "start";         giz[n] = "GIZLET_GAMEPAD_START";  def[n] = "start"
    sdl[++n] = "leftshoulder";  giz[n] = "GIZLET_GAMEPAD_L1";     def[n] = "left_shoulder"
    sdl[++n] = "rightshoulder"; giz[n] = "GIZLET_GAMEPAD_R1";     def[n] = "right_shoulder"
    sdl[++n] = "dpup";          giz[n] = "GIZLET_GAMEPAD_UP";     def[n] = "dpad_up"
    sdl[++n] = "dpdown";        giz[n] = "GIZLET_GAMEPAD_DOWN";   def[n] = "dpad_down"
    sdl[++n] = "dpleft";        giz[n] = "GIZLET_GAMEPAD_LEFT";   def[n] = "dpad_left"
    sdl[++n] = "dpright";       giz[n] = "GIZLET_GAMEPAD_RIGHT";  def[n] = "dpad_right"
}
{
    sub(/\r$/, "")
    eq = index($0, "=")
    if (eq > 1) {
        key = substr($0, 1, eq - 1)
        val = substr($0, eq + 1)
        has[key] = 1
        cfg[key] = val
    }
}
END {
    vbody = ""
    rbody = ""
    for (i = 1; i <= n; i++) {
        key = giz[i]
        raw = has[key] ? cfg[key] : def[i]
        if (raw == "") continue
        m = split(raw, parts, ",")
        for (j = 1; j <= m; j++) {
            p = parts[j]
            if (p in vpos) {
                ventry = sdl[i] ":" vpos[p]
                if (!(ventry in vemitted)) {
                    vemitted[ventry] = 1
                    vbody = vbody ventry ","
                }
            }
            if (p in pos) {
                entry = sdl[i] ":" pos[p]
                if (!(entry in emitted)) {
                    emitted[entry] = 1
                    rbody = rbody entry ","
                }
            }
        }
    }
    print "030081b85e0400008e02000010010000,Microsoft X-Box 360 pad," vbody "leftx:a0,lefty:a1,rightx:a3,righty:a4,platform:Linux,"
    print "030000005e0400008e02000010010000,Microsoft X-Box 360 pad," vbody "leftx:a0,lefty:a1,rightx:a3,righty:a4,platform:Linux,"
    print "19000000010000008811000088010000,r36s_Gamepad," rbody "leftx:a0,lefty:a1,rightx:a2,righty:a3,platform:Linux,"
}
'
        ;;

    keyboard)
        if [ "$#" -ne 2 ] || [ -z "$2" ]; then
            printf 'Usage: %s keyboard CONFIG_PATH\n' "$0" >&2
            exit 2
        fi
        config_path=$2
        config_dir=$(dirname -- "$config_path")
        mkdir -p "$config_dir"
        existing_config=
        if [ -f "$config_path" ]; then
            existing_config=$config_path
        fi
        tmp=$(mktemp "$config_dir/.config.XXXXXX")
        trap 'rm -f "$tmp"' EXIT INT TERM
        status=0
        SUPERTUX_CONFIG_PATH=$existing_config awk '
BEGIN {
    # W3C KeyboardEvent.code -> SDL2 SDL_Scancode (USB HID Usage Page 0x07).
    scancode["KeyA"] = 4;  scancode["KeyB"] = 5;  scancode["KeyC"] = 6;  scancode["KeyD"] = 7
    scancode["KeyE"] = 8;  scancode["KeyF"] = 9;  scancode["KeyG"] = 10; scancode["KeyH"] = 11
    scancode["KeyI"] = 12; scancode["KeyJ"] = 13; scancode["KeyK"] = 14; scancode["KeyL"] = 15
    scancode["KeyM"] = 16; scancode["KeyN"] = 17; scancode["KeyO"] = 18; scancode["KeyP"] = 19
    scancode["KeyQ"] = 20; scancode["KeyR"] = 21; scancode["KeyS"] = 22; scancode["KeyT"] = 23
    scancode["KeyU"] = 24; scancode["KeyV"] = 25; scancode["KeyW"] = 26; scancode["KeyX"] = 27
    scancode["KeyY"] = 28; scancode["KeyZ"] = 29

    scancode["Digit1"] = 30; scancode["Digit2"] = 31; scancode["Digit3"] = 32
    scancode["Digit4"] = 33; scancode["Digit5"] = 34; scancode["Digit6"] = 35
    scancode["Digit7"] = 36; scancode["Digit8"] = 37; scancode["Digit9"] = 38
    scancode["Digit0"] = 39

    scancode["Enter"]        = 40; scancode["Escape"]       = 41
    scancode["Backspace"]    = 42; scancode["Tab"]          = 43
    scancode["Space"]        = 44; scancode["Minus"]        = 45
    scancode["Equal"]        = 46; scancode["BracketLeft"]  = 47
    scancode["BracketRight"] = 48; scancode["Backslash"]    = 49
    scancode["Semicolon"]    = 51; scancode["Quote"]        = 52
    scancode["Backquote"]    = 53; scancode["Comma"]        = 54
    scancode["Period"]       = 55; scancode["Slash"]        = 56

    scancode["F1"]  = 58; scancode["F2"]  = 59; scancode["F3"]  = 60; scancode["F4"]  = 61
    scancode["F5"]  = 62; scancode["F6"]  = 63; scancode["F7"]  = 64; scancode["F8"]  = 65
    scancode["F9"]  = 66; scancode["F10"] = 67; scancode["F11"] = 68; scancode["F12"] = 69

    scancode["ArrowRight"] = 79; scancode["ArrowLeft"] = 80
    scancode["ArrowDown"]  = 81; scancode["ArrowUp"]   = 82

    scancode["ControlLeft"]  = 224; scancode["ShiftLeft"]  = 225
    scancode["AltLeft"]      = 226; scancode["MetaLeft"]   = 227
    scancode["ControlRight"] = 228; scancode["ShiftRight"] = 229
    scancode["AltRight"]     = 230; scancode["MetaRight"]  = 231

    n = 0
    ctl[++n] = "up";         pri[n] = "GIZLET_KEYBOARD_UP";                alt[n] = "GIZLET_KEYBOARD_LEFT_STICK_UP";     def[n] = "ArrowUp,KeyW"
    ctl[++n] = "down";       pri[n] = "GIZLET_KEYBOARD_DOWN";              alt[n] = "GIZLET_KEYBOARD_LEFT_STICK_DOWN";   def[n] = "ArrowDown,KeyS"
    ctl[++n] = "left";       pri[n] = "GIZLET_KEYBOARD_LEFT";              alt[n] = "GIZLET_KEYBOARD_LEFT_STICK_LEFT";   def[n] = "ArrowLeft,KeyA"
    ctl[++n] = "right";      pri[n] = "GIZLET_KEYBOARD_RIGHT";             alt[n] = "GIZLET_KEYBOARD_LEFT_STICK_RIGHT";  def[n] = "ArrowRight,KeyD"
    ctl[++n] = "jump";       pri[n] = "GIZLET_KEYBOARD_A";                 alt[n] = "";                                  def[n] = "Space,Enter,KeyK"
    ctl[++n] = "action";     pri[n] = "GIZLET_KEYBOARD_Y";                 alt[n] = "";                                  def[n] = "KeyU"
    ctl[++n] = "item";       pri[n] = "GIZLET_KEYBOARD_SELECT";            alt[n] = "";                                  def[n] = "KeyO"
    ctl[++n] = "peek-left";  pri[n] = "GIZLET_KEYBOARD_L1";                alt[n] = "GIZLET_KEYBOARD_RIGHT_STICK_LEFT";  def[n] = "KeyQ"
    ctl[++n] = "peek-right"; pri[n] = "GIZLET_KEYBOARD_R1";                alt[n] = "GIZLET_KEYBOARD_RIGHT_STICK_RIGHT"; def[n] = "KeyE"
    ctl[++n] = "peek-up";    pri[n] = "GIZLET_KEYBOARD_RIGHT_STICK_UP";    alt[n] = "";                                  def[n] = "KeyR"
    ctl[++n] = "peek-down";  pri[n] = "GIZLET_KEYBOARD_RIGHT_STICK_DOWN";  alt[n] = "";                                  def[n] = "KeyF"

    for (i = 1; i <= n; i++) {
        managed[ctl[i]] = 1
    }
    used_scancode[0] = 0; delete used_scancode
    kept[0] = ""; delete kept
}
function pick_scancode(list,    m, j, k, code, first_code, parts) {
    first_code = 0
    if (list == "") return 0
    m = split(list, parts, ",")
    for (j = 1; j <= m; j++) {
        k = parts[j]
        if (k in scancode) {
            code = scancode[k]
            if (first_code == 0) first_code = code
            if (!(code in used_scancode)) return code
        }
    }
    return first_code
}
function map_control_name(expr,    cleaned, s) {
    cleaned = expr
    gsub(/;[^\n]*/, "", cleaned)
    if (match(cleaned, /\([ \t\r\n]*control[ \t\r\n]+"[^"]*"[ \t\r\n]*\)/)) {
        s = substr(cleaned, RSTART, RLENGTH)
        sub(/^[^"]*"/, "", s)
        sub(/"[^"]*$/, "", s)
        return s
    }
    return ""
}
function build_keymap(preserved_count,    out, i) {
    out = "(keymap\n"
    out = out "      (version 1)\n"
    for (i = 1; i <= preserved_count; i++) {
        out = out "      " kept[i] "\n"
    }
    for (i = 1; i <= n; i++) {
        out = out "      (map\n"
        out = out "        (key " resolved_code[i] ")\n"
        out = out "        (control \"" ctl[i] "\")\n"
        out = out "      )\n"
    }
    out = out "    )"
    return out
}
{
    sub(/\r$/, "")
    eq = index($0, "=")
    if (eq > 1) {
        key = substr($0, 1, eq - 1)
        val = substr($0, eq + 1)
        has[key] = 1
        cfg[key] = val
    }
}
END {
    for (i = 1; i <= n; i++) {
        raw = has[pri[i]] ? cfg[pri[i]] : def[i]
        code = pick_scancode(raw)
        if (code == 0 && alt[i] != "" && has[alt[i]]) {
            code = pick_scancode(cfg[alt[i]])
        }
        if (code != 0) used_scancode[code] = 1
        resolved_code[i] = code
    }

    config_path = ENVIRON["SUPERTUX_CONFIG_PATH"]
    doc = ""
    if (config_path != "") {
        while ((rc = (getline line < config_path)) > 0) {
            doc = doc line "\n"
        }
        if (rc < 0) exit 1
        close(config_path)
    }

    trimmed = doc
    gsub(/[ \t\r\n]+/, "", trimmed)
    if (trimmed == "") {
        km = build_keymap(0)
        printf "(supertux-config\n  (control\n    %s\n  )\n)\n", km
        exit 0
    }

    len = length(doc)
    depth = 0
    in_str = 0
    esc = 0
    in_comment = 0
    root_close = 0
    ctrl_start = 0
    ctrl_close = 0
    km_start = 0
    km_close = 0
    kept_count = 0

    for (i = 1; i <= len; i++) {
        ch = substr(doc, i, 1)
        if (in_comment) {
            if (ch == "\n") in_comment = 0
            continue
        }
        if (in_str) {
            if (esc) {
                esc = 0
            } else if (ch == "\\") {
                esc = 1
            } else if (ch == "\"") {
                in_str = 0
            }
            continue
        }
        if (ch == ";") {
            if (depth > 0 && want_head[depth] && in_head_atom[depth]) want_head[depth] = 0
            in_comment = 1
            continue
        }
        if (ch == "\"") {
            if (depth > 0 && want_head[depth]) want_head[depth] = 0
            in_str = 1
            continue
        }
        if (ch == "(") {
            if (depth > 0 && want_head[depth]) want_head[depth] = 0
            depth++
            stack_start[depth] = i
            stack_head[depth] = ""
            want_head[depth] = 1
            in_head_atom[depth] = 0
            continue
        }
        if (ch == ")") {
            if (depth == 0) exit 3
            want_head[depth] = 0
            if (depth == 1 && stack_head[1] == "supertux-config" && root_close == 0) {
                root_close = i
            } else if (depth == 2 && root_close == 0 && stack_head[1] == "supertux-config" && stack_head[2] == "control" && ctrl_close == 0) {
                ctrl_start = stack_start[2]
                ctrl_close = i
            } else if (depth == 3 && root_close == 0 && stack_head[1] == "supertux-config" && stack_head[2] == "control" && stack_head[3] == "keymap" && ctrl_close == 0 && km_close == 0) {
                km_start = stack_start[3]
                km_close = i
            } else if (depth == 4 && root_close == 0 && stack_head[1] == "supertux-config" && stack_head[2] == "control" && stack_head[3] == "keymap" && ctrl_close == 0 && km_close == 0) {
                child = substr(doc, stack_start[4], i - stack_start[4] + 1)
                head = stack_head[4]
                if (head == "version") {
                    # Replaced with (version 1).
                } else if (head == "map") {
                    cname = map_control_name(child)
                    if (!(cname in managed)) {
                        kept[++kept_count] = child
                    }
                } else {
                    kept[++kept_count] = child
                }
            }
            depth--
            continue
        }
        if (ch == " " || ch == "\t" || ch == "\n" || ch == "\r") {
            if (depth > 0 && want_head[depth] && in_head_atom[depth]) want_head[depth] = 0
            continue
        }
        if (depth > 0 && want_head[depth]) {
            in_head_atom[depth] = 1
            stack_head[depth] = stack_head[depth] ch
        }
    }

    if (depth != 0 || in_str || root_close == 0) {
        exit 3
    }

    km = build_keymap(kept_count)
    if (km_start > 0 && km_close > 0) {
        out = substr(doc, 1, km_start - 1) km substr(doc, km_close + 1)
    } else if (ctrl_start > 0 && ctrl_close > 0) {
        out = substr(doc, 1, ctrl_close - 1) "\n    " km "\n  " substr(doc, ctrl_close)
    } else {
        out = substr(doc, 1, root_close - 1) "\n  (control\n    " km "\n  )\n" substr(doc, root_close)
    }
    printf "%s", out
}
' > "$tmp" || status=$?
        if [ "$status" -eq 0 ]; then
            chmod 0644 "$tmp"
            mv "$tmp" "$config_path"
        elif [ "$status" -eq 3 ]; then
            rm -f "$tmp"
            printf 'Warning: leaving unrecognized SuperTux config unchanged: %s\n' "$config_path" >&2
        else
            rm -f "$tmp"
            exit "$status"
        fi
        ;;

    *)
        printf 'Usage: %s gamepad | keyboard CONFIG_PATH\n' "$0" >&2
        exit 2
        ;;
esac
