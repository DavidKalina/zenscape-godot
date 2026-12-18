"""One Western Isles flight with F6 switching between three pacing modes.

Windows: run-frame-pacing.cmd. Optional PresentMon 2.x console executable
on PATH as PresentMon.exe or set PRESENTMON to its full path. No installer
or privilege changes. Each launch has its own folder under scratch/pacing.
"""
import contextlib
import csv
from datetime import datetime
import io
import itertools
import math
import os
from pathlib import Path
import shutil
import subprocess
import sys
import time

import frame_report
import play


class DisplayCapture:
    """Track the game PID, which can differ from the Windows console wrapper."""

    def __init__(self, folder):
        self.folder = folder
        self.tool = None
        if sys.platform == "win32":
            self.tool = os.environ.get("PRESENTMON") or shutil.which("PresentMon.exe")
        self.proc = None
        self.screen = ""
        self.status = "Engine timings only. Optional PresentMon console tool unavailable."

    def line(self, line):
        if line.startswith("Frame log: "):
            self.screen = line.strip().removeprefix("Frame log: ")
        if not self.tool or self.proc or not line.startswith("Frame log PID "):
            return
        pid = line.split()[-1]
        if not pid.isdecimal():
            return
        # CPython on Windows uses QueryPerformanceCounter for perf_counter.
        # Keep a common origin with the game's unix_ms for matching stretches.
        self.offset_ms = (time.time_ns() - time.perf_counter_ns()) / 1e6
        args = [self.tool, "--process_id", pid, "--session_name", "ZenScape-" + pid,
                "--output_file", str(self.folder / "display.csv"), "--v2_metrics",
                "--qpc_time_ms", "--no_console_stats", "--no_track_input", "--terminate_on_proc_exit"]
        self.status = "Engine timings only. Check presentmon.log for capture errors."
        try:
            with (self.folder / "presentmon.log").open("w") as log:
                self.proc = subprocess.Popen(args, stdout=log, stderr=subprocess.STDOUT,
                                             stdin=subprocess.DEVNULL)
        except OSError as exc:
            self.status = f"Engine timings only. PresentMon could not start ({exc})."

    def finish(self):
        if not self.proc:
            return []
        try:
            self.proc.wait(timeout=5)
        except subprocess.TimeoutExpired:
            self.proc.terminate()
            self.proc.wait()
        try:
            with (self.folder / "display.csv").open(encoding="utf-8-sig", newline="") as f:
                samples = []
                for row in csv.DictReader(f):
                    try:
                        start = float(row["CPUStartQPCTime"]) + self.offset_ms
                        duration = float(row["DisplayedTime"])
                    except (TypeError, ValueError):  # NA for dropped frames
                        continue
                    if duration > 0 and math.isfinite(duration):
                        samples.append((start, duration))
        except (OSError, KeyError, csv.Error, UnicodeError):
            return []
        if samples:
            self.status = f"PresentMon displayed frames. QPC to Unix offset {self.offset_ms:.3f} ms."
        return samples


def stats(label, times):
    changes = sorted(abs(b-a) for a, b in zip(times, times[1:]))
    times = sorted(times)
    slow = sum(t > 25 for t in times)
    p = frame_report.pct
    print(f"  {label:7} {len(times):5d} frames   {1000*len(times)/sum(times):5.1f} FPS   "
          f"median {p(times, .50):5.2f}   p95 {p(times, .95):5.2f}   p99 {p(times, .99):5.2f} ms   "
          f"over 25 ms {slow} ({slow/len(times):.1%})")
    if changes:
        print(f"          p95 change between consecutive frames {p(changes, .95):.2f} ms")


def compare(rows, display):
    names = {1: "A  V-Sync", 2: "B  V-Sync + 60", 3: "C  60 cap, V-Sync off"}
    print("Flight stretches in order. Loading, menus, lost focus and settling excluded.")
    seen = set()
    for mode, group in itertools.groupby(rows, lambda r: r.get("pacing", 0)):
        if mode not in names:
            continue
        run = list(group)
        if len(run) < 2:
            continue
        seen.add(mode)
        a, b = run[0], run[-1]
        print(f"\n{names[mode]}    {a['t']:.1f} to {b['t']:.1f} s    "
              f"3D {a['scale']:.0f}%    cap {a['cap']:.0f}    Godot V-Sync mode {a['vsync']:.0f}")
        stats("Engine", [r["frame"] for r in run])
        matched = [ms for stamp, ms in display if a["unix_ms"] <= stamp <= b["unix_ms"]]
        if matched:
            stats("Display", matched)
        elif display:
            print("  No matching display samples.")
    if len(seen) < 3:
        print("\nUse F6 to cycle through A, B and C. Fly for at least 20 seconds per mode.")


def main():
    folder = play.ROOT / "scratch" / "pacing" / datetime.now().strftime("%Y%m%d-%H%M%S-%f")
    folder.mkdir(parents=True)
    target = "res://" + folder.relative_to(play.ROOT).as_posix()
    capture = DisplayCapture(folder)
    print("F6 switches pacing. Fly the same area for 20-30 seconds per mode, then quit.")
    code = play.main(["--", "--no-title", "--world=stunt_park", "--seed=1", "--pacing-test",
                      "--dynamic-res=0", f"--frame-log={target}/frames.csv",
                      f"--record={target}/route.flight"], on_output=capture.line)
    display = capture.finish()
    path = folder / "frames.csv"
    if not path.is_file():
        print("No frame log was recorded.")
        return code or 1
    output = io.StringIO()
    with contextlib.redirect_stdout(output):
        print(capture.status)
        if capture.screen:
            print("At launch,", capture.screen)
        compare(frame_report.load(path, 0), display)
    print(output.getvalue())
    with (folder / "report.txt").open("w", encoding="utf-8") as f, contextlib.redirect_stdout(f):
        print(output.getvalue())
        print("Full engine trace including transitions")
        frame_report.report(path, 0, 15)
    print("Report and flight files in", folder)
    return code


if __name__ == "__main__":
    sys.exit(main())
