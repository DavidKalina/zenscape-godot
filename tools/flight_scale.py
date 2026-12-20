#!/usr/bin/env python3
"""Replay the December 19 Windows flight at three fixed scales on two revisions.

    python tools/flight_scale.py
    python tools/flight_scale.py --dec10 ../zs-dec10
    python tools/flight_scale.py --check  # short headless rehearsal, no timings

Run from the PR checkout. Reuse an existing December 10 worktree, or supply
--godot-cpp to prepare one on Windows. The game and the two native extensions
stay in their own checkouts. Only the driver, route and camera are shared.
"""
from __future__ import annotations

import argparse
import contextlib
import csv
from datetime import datetime
import json
import math
import os
from pathlib import Path
import shutil
import statistics
import subprocess
import sys
import tempfile

import frame_report
import godot
import shot

ROOT = godot.ROOT
DEC10 = "42d8878c25217b5619ae6be659a15d3d6a54f814"
SOURCE = ROOT / "docs/perf/2026-12-19/flight-pr73-e5821517f.csv"
DRIVER = ROOT / "tools/harness/flight_scale.gd"
# Alternate which build goes first. The first current pass records the chase.
PLAN = [(build, scale) for scale in (50, 75, 100)
        for build in (("dec10", "current") if scale == 75 else ("current", "dec10"))]
SCENE = ["--no-title", "--world=nahanni", "--seed=1", "--at=-80,3998", "--heading=0",
         "--preset=full", "--grass-level=ultra", "--weather=fair", "--hour=7.3",
         "--native-kernels", "--dynamic-res=0", "--uncapped"]


def git(root, *args):
    return subprocess.check_output(["git", *args], cwd=root, encoding="utf-8").strip()


def tool(root, name, *args):
    subprocess.run([sys.executable, f"tools/{name}.py", *args], cwd=root, check=True)


def baseline(path, cpp):
    if path:
        return path.resolve()
    # -z preserves spaces and non-ASCII paths on Windows.
    listing = git(ROOT, "worktree", "list", "--porcelain", "-z")
    for entry in listing.split("\0\0"):
        fields = entry.split("\0")
        if "HEAD " + DEC10 in fields and "prunable" not in entry:
            folder = Path(fields[0].removeprefix("worktree "))
            if folder.is_dir():
                return folder
    folder = ROOT.parent / "zs-dec10"
    if not folder.exists():
        if not cpp:
            sys.exit("No December 10 checkout found. Pass --dec10 PATH to an existing one, "
                     "or --godot-cpp PATH to set up ../zs-dec10 on Windows.")
        git(ROOT, "worktree", "add", "--detach", str(folder), DEC10)
        tool(ROOT, "worktree", "setup", folder, "--no-import", "--from", ROOT)
    return folder


def prepare(root, cpp):
    # Do not trust a copied DLL or timestamps. Check the editor's actual
    # template_debug build against the sources in this checkout.
    if os.name == "nt":
        native = root / "native/terrain_kernels"
        dll = native / "bin/zenscape_kernels.windows.template_debug.x86_64.dll"
        stamp = dll.with_suffix(".dll.sources")
        expected = subprocess.check_output(
            [sys.executable, "-c", "from native_stamp import source_hash; print(source_hash())"],
            cwd=root / "tools", text=True).strip()

        def ready():
            return (dll.is_file() and stamp.is_file() and stamp.read_text().strip() == expected
                    and (native / "zenscape_kernels.gdextension").is_file())

        if not ready() and cpp:
            for target in ("template_debug", "template_release"):
                tool(root, "build_native_kernels", "--godot", godot.find_godot(),
                     "--godot-cpp", cpp, "--arch", "x86_64", "--target", target)
        if not ready():
            sys.exit(f"Missing or stale Windows kernel in {root}. Rerun with --godot-cpp PATH to rebuild.")
    else:
        tool(root, "native_stamp")
    tool(root, "godot", "--import")


def route(path, check):
    # Remove the one pause without joining across a change of position.
    # Interpolate onto a common simulation clock. One CSV row per rendered
    # frame would replay the slowest parts of the original flight too fast.
    times, samples = [], []
    pause = 0.0
    with SOURCE.open(newline="") as f:
        for r in csv.DictReader(f):
            point = tuple(float(r[k]) for k in ("x", "y", "z", "speed"))
            if float(r["frame"]) > 10000:
                if not samples or samples[-1] != point:
                    raise ValueError("Unexpected discontinuity in flight log")
                pause = float(r["t"]) - times[-1]
                continue
            times.append(float(r["t"]) - pause)
            samples.append(point)
    if not 192 < pause < 193 or len(samples) != 11410:
        raise ValueError("Expected the PR's full e5821517f flight")
    start = math.ceil((20 - times[0]) * 60)
    points = []
    j = 1
    for i in range(round((times[-1] - times[0]) * 60) + 1):
        t = min(times[-1], times[0] + i / 60)
        while times[j] < t:
            j += 1
        u = (t - times[j-1]) / (times[j] - times[j-1])
        points.append(tuple(a + (b-a)*u for a, b in zip(samples[j-1], samples[j])))
    # Positions were rounded to metres. Average seven samples to suppress
    # visible steps and infer direction over a wider 0.4 second span.
    smooth = []
    for i in range(len(points)):
        near = points[max(0, i-3):i+4]
        smooth.append(tuple(sum(v) / len(near) for v in zip(*near)))
    heading = pitch = 0.0
    track = []
    for i, point in enumerate(smooth):
        a, b = smooth[max(0, i-12)], smooth[min(len(smooth)-1, i+12)]
        dx, dy, dz = (b[k] - a[k] for k in range(3))
        if math.hypot(dx, dz) > 1:
            heading = math.atan2(-dx, -dz)
            pitch = math.atan2(dy, math.hypot(dx, dz))
        track.append((*point, heading, pitch))
    if check:
        start, track = 30, track[:90]
    with path.open("w", newline="") as f:
        csv.writer(f, lineterminator="\n").writerows(track)
    return start, track


def launch(root, driver, out, name, scale, start, count, check):
    csv_path = out / (name + ".csv")
    args = ["--path", str(root), "-s", driver, "--fixed-fps", "60"]
    if not check:
        args += ["--rendering-method", "forward_plus", "--windowed",
                 "--position", "0,0", "--resolution", "2560x1440"]
    # Fixed simulation delta, uncapped wall clock. FrameLog uses monotonic
    # time, not Godot's simulated delta, for frame costs.
    args += ["--", "--no-title", "--win=keep", "--win-ontop=0", "--width=2560", "--height=1440",
             "--timeout=870", f"--track={(out/'track.csv').as_posix()}",
             f"--output={csv_path.as_posix()}", f"--poses={(out/'camera.bin').as_posix()}",
             f"--count={count}", f"--measure={start}"]
    if name == "current-50":
        args.append("--record-camera")
    args += ["--scene-args", *SCENE, f"--render-scale={scale / 100}"]
    if not check:
        shot.window_lock()
    try:
        result = godot.run(args, rendered=not check, timeout=900, check_import=False)
    finally:
        if not check:
            shot.LOCK.unlink(missing_ok=True)
    log = out / (name + ".log")
    log.write_text(result["output"], encoding="utf-8")
    reports = [json.loads(line[7:]) for line in result["output"].splitlines() if line.startswith("RESULT ")]
    if (godot.status(result) or not reports or reports[-1]["failures"]
            or reports[-1].get("samples") != count-start):
        lines, _ = godot.filtered(result["output"])
        print("\n".join(lines[-16:]))
        sys.exit(f"{name} did not finish cleanly. See {log}")
    return csv_path


def measure(path, scale, expected, check):
    rows = frame_report.load(path, 0)
    # Local: December 10 logs the frames drawn before the log opened on its
    # first row, and the loader drops that row.
    if len(rows) == len(expected) - 1 and path.stem.startswith("dec10"):
        expected = expected[1:]
    if len(rows) != len(expected) or any(r["scale"] != scale for r in rows):
        sys.exit(f"Wrong sample count or scale in {path}")
    for i, (sample, pose) in enumerate(zip(rows, expected)):
        if (any(abs(sample[k]-pose[j]) > .501 for j, k in enumerate("xyz"))
                or abs(sample["speed"]-pose[3]) > .051):
            sys.exit(f"Replay diverged at sample {i} in {path}")
    if check:
        return
    if any(r["drawn"] != 1 or r["render_gpu"] <= 0 or r["draws"] <= 0 for r in rows):
        sys.exit(f"Missing GPU timing or undrawn frames in {path}. Keep the game visible.")
    with path.with_suffix(".report.txt").open("w", encoding="utf-8") as f, contextlib.redirect_stdout(f):
        s = frame_report.report(path, 0, 12)
    means = {k: round(statistics.mean(r[k] for r in rows), 3)
             for k in ("frame", "render_gpu", "tick", "render_cpu", "draws", "objects")}
    return {"run": path.stem, "scale": scale, "fps": s["fps"], **means,
            **{k: s[k] for k in ("p95", "p99", "worst", "over_25", "over_50", "frames")}}


def package(out, results):
    with (out / "summary.csv").open("w", newline="") as f:
        writer = csv.DictWriter(f, fieldnames=results[0])
        writer.writeheader()
        writer.writerows(sorted(results, key=lambda r: (r["scale"], r["run"])))
    runs = {r["run"]: r for r in results}
    lines = ["Milliseconds, current minus December 10. Positive means slower.",
             "Scale     Frame       GPU      Tick    Render CPU      p99"]
    for scale in (50, 75, 100):
        old, new = runs[f"dec10-{scale}"], runs[f"current-{scale}"]
        delta = [new[k] - old[k] for k in ("frame", "render_gpu", "tick", "render_cpu", "p99")]
        lines.append(f"{scale:4d}% {delta[0]:9.2f} {delta[1]:9.2f} {delta[2]:9.2f} {delta[3]:13.2f} {delta[4]:8.2f}")
    comparison = "\n".join(lines)
    print(comparison)
    (out / "comparison.txt").write_text(comparison + "\n", encoding="utf-8")
    print("Done. Share this ZIP:", shutil.make_archive(str(out), "zip", out))


def main():
    p = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    p.add_argument("--dec10", type=Path, help="existing December 10 checkout (auto-detected by default)")
    p.add_argument("--godot-cpp", type=Path, help="allow creating a December 10 worktree and rebuilding missing/stale Windows kernels")
    p.add_argument("--check", action="store_true", help="rehearse all six launches headlessly, no GPU results")
    args = p.parse_args()
    cpp = args.godot_cpp.resolve() if args.godot_cpp else None
    if cpp and (os.name != "nt" or not (cpp / "SConstruct").is_file()):
        p.error("--godot-cpp needs a Windows godot-cpp checkout")
    roots, heads = {}, {}
    for name in ("current", "dec10"):
        # Setup of a new worktree copies ignored files from the PR checkout.
        # Make its native build and extension UID available first.
        root = ROOT if name == "current" else baseline(args.dec10, cpp)
        if not (root / "project.godot").is_file():
            p.error(f"Not a game checkout: {root}")
        roots[name] = root
        heads[name] = git(root, "rev-parse", "HEAD")
        if (name == "dec10") != (heads[name] == DEC10):
            sys.exit("Expected a PR checkout and a separate December 10 checkout at " + DEC10)
        print(name, heads[name], root, flush=True)
        if git(root, "diff", "--name-only", "HEAD", "--", "scripts", "studies", "shaders", "native", "project.godot"):
            sys.exit(f"Uncommitted game changes in {root}. Use a clean build for comparison.")
        prepare(root, cpp)
    label = "check" if args.check else "windows"
    out = ROOT / "scratch" / ("flight-scale-" + label + datetime.now().strftime("-%Y%m%d-%H%M%S"))
    out.mkdir(parents=True)
    start, track = route(out / "track.csv", args.check)
    print(f"{len(track)-start} measured poses each. Output: {out}", flush=True)
    manifest = dict(revisions=heads, source=SOURCE.name, flags=SCENE, plan=PLAN,
                    resolution=[2560, 1440], simulation_hz=60, first_sample=start, count=len(track),
                    headless=args.check, camera="current-50 chase, saved for the other five runs")
    (out / "setup.json").write_text(json.dumps(manifest, indent=2))
    with tempfile.TemporaryDirectory(dir=roots["dec10"]/"scratch") as folder:
        copy = Path(folder) / DRIVER.name
        shutil.copyfile(DRIVER, copy)
        drivers = {"current": DRIVER, "dec10": copy}
        results = []
        for index, (build, scale) in enumerate(PLAN, 1):
            name = f"{build}-{scale}"
            print(f"[{index}/6] {name}", flush=True)
            root = roots[build]
            script = "res://" + drivers[build].relative_to(root).as_posix()
            path = launch(root, script, out, name, scale, start, len(track), args.check)
            row = measure(path, scale, track[start:], args.check)
            if row:
                results.append(row)
                print(f"  {row['fps']} FPS, GPU {row['render_gpu']} ms, tick {row['tick']} ms, p99 {row['p99']} ms", flush=True)
    if args.check:
        print("Headless route and log checks passed. No GPU timings measured.")
        return
    package(out, results)


if __name__ == "__main__":
    main()
