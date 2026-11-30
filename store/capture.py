"""Capture frames from a SuperTux window in an isolated Xvfb display."""

import ctypes as ct
import sys
import time
from pathlib import Path

from PIL import ImageGrab

output = Path(sys.argv[1])
xlib = ct.CDLL("libX11.so.6")
xtest = ct.CDLL("libXtst.so.6")
xlib.XOpenDisplay.restype = ct.c_void_p
xlib.XKeysymToKeycode.argtypes = [ct.c_void_p, ct.c_ulong]
xlib.XFlush.argtypes = [ct.c_void_p]
xtest.XTestFakeKeyEvent.argtypes = [ct.c_void_p, ct.c_uint, ct.c_int, ct.c_ulong]
display = xlib.XOpenDisplay(None)
assert display


def key(symbol, pressed):
    xtest.XTestFakeKeyEvent(display, xlib.XKeysymToKeycode(display, symbol), pressed, 0)
    xlib.XFlush(display)


if "level" in sys.argv[2:]:
    time.sleep(2)
    key(0xFF0D, 1)
    time.sleep(0.15)
    key(0xFF0D, 0)
    time.sleep(0.5)
    key(0x20, 1)
    time.sleep(0.15)
    key(0x20, 0)
time.sleep(2)
frame = ImageGrab.grab()
assert frame.size == (640, 480)
frame.save(output)
