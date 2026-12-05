#!/usr/bin/env python3
"""Compile and run the simulations with Icarus Verilog (macOS, Windows, Linux).

    python3 sim/run.py all                 compile everything + run every sim/tb_*.sv
    python3 sim/run.py lint                compile the whole design only
    python3 sim/run.py tb_game             run one testbench
    python3 sim/run.py frame               picture of the screen -> build/frame.png
        --frames 90        simulate 90 game frames before the picture
        --hold D,LEFT      keys held down (A D W S C V LEFT RIGHT UP DOWN [ ] ESC P)
        --tap W            keys pressed and released at the start
        --map 1            force the map (0 Shipwreck, 1 Stone Floe, 2 Ice Cavern)
        --screen 0         force the screen (0 Title ... 6 Result), for menu design
        --classes 0,2      force the two classes
        --out build/x.png  output file

If iverilog is not on PATH, set IVERILOG_DIR to the folder that contains it.
(On Windows use `python` instead of `python3`.)
"""
import os
import shutil
import struct
import subprocess
import sys
import zlib
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
BUILD = ROOT / "build"
MEM = ROOT / "mem"

KEYS = {
    "A": 0x1C, "D": 0x23, "W": 0x1D, "S": 0x1B, "C": 0x21, "V": 0x2A,
    "LEFT": 0x16B, "RIGHT": 0x174, "UP": 0x175, "DOWN": 0x172,
    "[": 0x54, "]": 0x5B, "ESC": 0x76, "P": 0x4D,
}


def tool(name):
    folder = os.environ.get("IVERILOG_DIR")
    found = shutil.which(name, path=folder) if folder else shutil.which(name)
    if not found:
        sys.exit(f"{name} not found. Install Icarus Verilog (see README.md).")
    return found


def sources(extra):
    package = ROOT / "rtl" / "penguin_pkg.sv"
    rtl = [package] + sorted(p for p in (ROOT / "rtl").glob("*.sv") if p != package)
    debug = sorted((ROOT / "rtl" / "debug").glob("*.sv"))
    return [str(p) for p in rtl + debug + extra]


def compile_design(top, extra, output):
    BUILD.mkdir(exist_ok=True)
    cmd = [tool("iverilog"), "-g2012", "-Wall", "-Wno-timescale", "-s", top,
           "-o", str(output)] + sources(extra)
    result = subprocess.run(cmd, capture_output=True, text=True, cwd=MEM)
    log = (result.stdout + result.stderr).splitlines()
    # "sorry: constant selects" is a harmless Icarus notice.
    log = [line for line in log if "sorry: constant selects" not in line]
    for line in log:
        print(line)
    # An implicit wire is almost always a typo: treat it as an error.
    if result.returncode or any("implicit definition" in line for line in log):
        sys.exit(f"compile failed: {top}")


def simulate(vvp_file, plusargs=()):
    result = subprocess.run([tool("vvp"), "-n", str(vvp_file), *plusargs],
                            capture_output=True, text=True, cwd=MEM)
    text = result.stdout + result.stderr
    print(text, end="")
    return result.returncode == 0 and "FATAL" not in text, text


def run_testbench(name):
    path = ROOT / "sim" / f"{name}.sv"
    if not path.exists():
        sys.exit(f"no such testbench: {path}")
    output = BUILD / f"{name}.vvp"
    compile_design(name, [path], output)
    ok, text = simulate(output)
    ok = ok and "PASS" in text
    print(f"[{'PASS' if ok else 'FAIL'}] {name}")
    return ok


def write_png(path, width, height, rgb):
    def chunk(kind, data):
        body = kind + data
        return struct.pack(">I", len(data)) + body + struct.pack(">I", zlib.crc32(body))
    rows = b"".join(b"\x00" + rgb[y * width * 3:(y + 1) * width * 3] for y in range(height))
    path.write_bytes(b"\x89PNG\r\n\x1a\n"
                     + chunk(b"IHDR", struct.pack(">IIBBBBB", width, height, 8, 2, 0, 0, 0))
                     + chunk(b"IDAT", zlib.compress(rows, 9))
                     + chunk(b"IEND", b""))


def frame(args):
    options = {"--frames": "30", "--hold": "", "--tap": "", "--map": None,
               "--screen": None, "--classes": None, "--out": "build/frame.png"}
    while args:
        key = args.pop(0)
        if key not in options or not args:
            sys.exit(__doc__)
        options[key] = args.pop(0)

    def codes(text):
        names = [n for n in text.upper().split(",") if n]
        unknown = [n for n in names if n not in KEYS]
        if unknown:
            sys.exit(f"unknown key(s): {unknown}")
        return [KEYS[n] for n in names]

    raw = BUILD / "frame.rgb"
    if raw.exists():
        raw.unlink()
    # relative to mem/ so a long folder path cannot overflow the testbench
    plus = [f"+FRAMES={int(options['--frames'])}", "+OUT=../build/frame.rgb"]
    for prefix, text in (("HOLD", options["--hold"]), ("TAP", options["--tap"])):
        for index, code in enumerate(codes(text)):
            plus.append(f"+{prefix}{index}={code:x}")
    if options["--map"] is not None:
        plus.append(f"+MAP={int(options['--map'])}")
    if options["--screen"] is not None:
        plus.append(f"+SCREEN={int(options['--screen'])}")
    if options["--classes"] is not None:
        one, two = options["--classes"].split(",")
        plus += [f"+CLASS1={int(one)}", f"+CLASS2={int(two)}"]

    output = BUILD / "tb_frame.vvp"
    compile_design("frame_dump", [ROOT / "sim" / "frame_dump.sv"], output)
    ok, _ = simulate(output, plus)
    if not ok or not raw.exists():
        sys.exit("frame simulation failed")
    target = Path(options["--out"])
    if not target.is_absolute():
        target = ROOT / target
    target.parent.mkdir(parents=True, exist_ok=True)
    write_png(target, 640, 480, raw.read_bytes())
    print(f"wrote {target}")


def main():
    args = sys.argv[1:]
    if not args:
        sys.exit(__doc__)
    command = args.pop(0)
    if command == "lint":
        compile_design("arena_top", [], BUILD / "lint.vvp")
        print("[PASS] lint")
    elif command == "frame":
        frame(args)
    elif command == "all":
        compile_design("arena_top", [], BUILD / "lint.vvp")
        print("[PASS] lint")
        benches = sorted(p.stem for p in (ROOT / "sim").glob("tb_*.sv"))
        failed = [name for name in benches if not run_testbench(name)]
        print(f"{len(benches) - len(failed)}/{len(benches)} testbenches passed")
        sys.exit(1 if failed else 0)
    else:
        if not run_testbench(command):
            sys.exit(1)


if __name__ == "__main__":
    main()
