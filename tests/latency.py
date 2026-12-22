#!/usr/bin/env python3
"""Measure folder loading from outside the application.

The probe drives a window on the current X display through the location bar.
It needs no instrumentation in the program, so any two builds can be compared.

  first rows   the list area differs from the empty start folder
  complete     the process has used no CPU time for 400 ms
  input stall  longest _NET_WM_PING round trip. GDK answers a ping from the
               GTK main loop, so a blocked UI thread delays the reply.
"""
import ctypes as C
import json
import os
import subprocess
import sys
import threading
import time

X = C.CDLL('libX11.so.6')
P, L, UL, I = C.c_void_p, C.c_long, C.c_ulong, C.c_int
X.XOpenDisplay.restype = P
X.XOpenDisplay.argtypes = [C.c_char_p]
X.XDefaultRootWindow.restype = UL
X.XDefaultRootWindow.argtypes = [P]
X.XInternAtom.restype = UL
X.XInternAtom.argtypes = [P, C.c_char_p, I]
X.XSelectInput.argtypes = [P, UL, L]
X.XSendEvent.argtypes = [P, UL, I, L, P]
X.XPending.argtypes = [P]
X.XNextEvent.argtypes = [P, P]
X.XFlush.argtypes = [P]
X.XSync.argtypes = [P, I]
X.XFree.argtypes = [P]
X.XInitThreads()
X.XGetImage.restype = P
X.XGetImage.argtypes = [P, UL, I, I, C.c_uint, C.c_uint, UL, I]


class Client(C.Structure):
    _fields_ = [('type', I), ('serial', UL), ('send', I), ('display', P), ('window', UL),
                ('kind', UL), ('format', I), ('data', L * 5)]


class Event(C.Union):
    _fields_ = [('type', I), ('client', Client), ('pad', L * 24)]


class Image(C.Structure):
    _fields_ = [('width', I), ('height', I), ('xoffset', I), ('format', I), ('data', P),
                ('byte_order', I), ('unit', I), ('bit_order', I), ('pad', I), ('depth', I),
                ('stride', I)]


class Pinger(threading.Thread):
    """Ping every 10 ms. Keep the longest reply and any ping still waiting."""

    def __init__(self, window):
        super().__init__(daemon=True)
        self.window, self.stop, self.worst, self.times = window, False, 0.0, []

    def run(self):
        display = X.XOpenDisplay(None)
        root = X.XDefaultRootWindow(display)
        protocols = X.XInternAtom(display, b'WM_PROTOCOLS', 0)
        ping = X.XInternAtom(display, b'_NET_WM_PING', 0)
        X.XSelectInput(display, root, 1 << 19)
        number, waiting = 0, {}
        while not self.stop or waiting:
            now = time.monotonic()
            if not self.stop and len(waiting) < 400:
                number += 1
                event = Event()
                event.client = Client(33, 0, 1, display, self.window, protocols, 32,
                                      (L * 5)(ping, number, self.window, 0, 0))
                X.XSendEvent(display, self.window, 0, 0, C.byref(event))
                X.XFlush(display)
                waiting[number] = now
            while X.XPending(display):
                event = Event()
                X.XNextEvent(display, C.byref(event))
                if event.type == 33 and event.client.kind == protocols:
                    sent = waiting.pop(event.client.data[1], None)
                    if sent:
                        self.times.append(time.monotonic() - sent)
            if self.stop and waiting and now - max(waiting.values()) > 30:
                break
            time.sleep(0.01)
        self.times.sort()


def tool(*args):
    return subprocess.run(['xdotool', *map(str, args)], check=True, capture_output=True, text=True).stdout.strip()


def cpu(pid):
    with open(f'/proc/{pid}/stat') as stat:
        fields = stat.read().rsplit(') ', 1)[1].split()
    return int(fields[11]) + int(fields[12])


def peak(pid):
    with open(f'/proc/{pid}/status') as status:
        return next(int(line.split()[1]) for line in status if line.startswith('VmHWM')) / 1024


def pixels(display, window):
    # The middle of the file area. This avoids the sidebar, bars and headings.
    image = X.XGetImage(display, window, 240, 230, 300, 260, (1 << 32) - 1, 2)
    view = C.cast(image, C.POINTER(Image)).contents
    data = C.string_at(view.data, view.stride * view.height)
    X.XFree(view.data)
    X.XFree(image)
    return data


def go(window, path):
    tool('key', 'ctrl+l')
    time.sleep(0.25)
    tool('type', '--delay', 1, path)
    time.sleep(0.5)


def measure(binary, start, folder):
    app = subprocess.Popen([binary, start], stderr=subprocess.DEVNULL)
    try:
        window = int(tool('search', '--onlyvisible', '--sync', '--pid', app.pid, '--name', 'Rattle Files').split()[0])
        time.sleep(0.5)
        tool('windowfocus', window)
        time.sleep(1)
        display = X.XOpenDisplay(None)
        go(window, folder)
        X.XSync(display, 0)
        blank = pixels(display, window)
        probe = Pinger(window)
        probe.start()
        time.sleep(0.1)
        begin = time.monotonic()
        tool('key', 'Return')
        first = None
        used, quiet = cpu(app.pid), begin
        while True:
            now = time.monotonic()
            if first is None and pixels(display, window) != blank:
                first = now - begin
            current = cpu(app.pid)
            if current != used:
                used, quiet = current, now
            elif first is not None and now - quiet > 0.4:
                break
            if now - begin > 180:
                raise SystemExit('Timed out')
            time.sleep(0.015)
        probe.stop = True
        probe.join()
        times = probe.times
        return {
            'first_rows_ms': round(first * 1000), 'complete_ms': round((quiet - begin) * 1000),
            'input_stall_ms': round(times[-1] * 1000), 'input_p95_ms': round(times[int(len(times) * .95)] * 1000),
            'peak_rss_mib': round(peak(app.pid)),
        }
    finally:
        app.kill()
        app.wait()


if __name__ == '__main__':
    if len(sys.argv) < 4:
        raise SystemExit('Usage: latency.py BINARY EMPTY_FOLDER FOLDER...')
    binary, start, *folders = sys.argv[1:]
    for folder in folders:
        for _ in range(int(os.environ.get('RUNS', 3))):
            print(json.dumps({'folder': os.path.basename(folder)} | measure(binary, start, folder)), flush=True)
