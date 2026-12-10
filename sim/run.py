#!/usr/bin/env python3
"""Compile and run the simulations with Icarus Verilog (macOS, Windows, Linux).

    python3 sim/run.py all                 compile everything + run every sim/tb_*.sv
    python3 sim/run.py lint                compile the whole design only
    python3 sim/run.py tb_game             run one testbench
    python3 sim/run.py frame               picture of the screen -> build/frame.png
        --frames 90        simulate 90 game frames before the picture
        --hold D,LEFT      keys held down (A D W S LSHIFT LCTRL LEFT RIGHT UP DOWN RSHIFT RCTRL ESC P)
        --tap W            keys pressed and released at the start
        --wait 6           frames between the taps and the holds (jump, then act in the air)
        --map 1            force the map (0 Shipwreck, 1 Stone Floe, 2 Ice Cavern)
        --screen 0         force the screen (0 Title ... 6 Result, 7 How to Play), for menu design
        --page 2           with --screen 7: show page 2 of How to Play (default page 1)
        --cursor 1         with --screen 0: highlight HOW TO PLAY on the title
        --classes 0,2      force the two classes
        --winner 1         force a finished match for the Result screen (1 P1, 2 P2)
        --banner 3         force a battle banner (1/2 ring-out, 3 sudden death, 4 low gravity)
        --event 0          start a polar surprise (0 orca, 1 blizzard, 2 golden fish, 3 cracking ice, 4 low gravity)
        --evwait 85        frames between the surprise and the picture
        --platforms        draw the collision surfaces over the picture
        --out build/x.png  output file
    python3 sim/run.py screens             every screen in SCREENS -> docs/screens/*.png

If iverilog is not on PATH, set IVERILOG_DIR to the folder that contains it.
(On Windows use `python` instead of `python3`.)
"""
import os
import shutil
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "tools"))
from png_io import write_png  # noqa: E402
BUILD = ROOT / "build"
MEM = ROOT / "mem"

KEYS = {
    "A": 0x1C, "D": 0x23, "W": 0x1D, "S": 0x1B, "LSHIFT": 0x12, "LCTRL": 0x14,
    "LEFT": 0x16B, "RIGHT": 0x174, "UP": 0x175, "DOWN": 0x172,
    "RSHIFT": 0x159, "RCTRL": 0x114, "ESC": 0x76, "P": 0x4D,
}

# Gallery for docs/screens.md: (file name, frame options).
# Classes: 0 Agile, 1 Heavy, 2 High Jumper. Maps: 0 Shipwreck, 1 Stone Floe, 2 Ice Cavern.
SCREENS = [
    ("23-orca-warning", "--map 1 --classes 0,1 --frames 40 --event 0 --evwait 30"),
    ("24-orca-leap", "--map 0 --classes 0,1 --frames 40 --event 0 --evwait 85"),
    ("25-blizzard", "--map 1 --classes 0,1 --frames 40 --event 1 --evwait 60"),
    ("26-golden-fish", "--map 2 --classes 0,1 --frames 40 --event 2 --evwait 70"),
    ("27-cracking-ice", "--map 1 --classes 0,1 --frames 40 --event 3 --evwait 40"),
    ("28-ice-broken", "--map 1 --classes 0,1 --frames 40 --event 3 --evwait 110"),
    ("29-ring-out", "--map 0 --classes 0,1 --frames 60 --banner 1"),
    ("01-title", "--screen 0"),
    ("02-map-vote", "--screen 1"),
    ("03-char-select", "--screen 2"),
    ("04-countdown", "--screen 3"),
    ("05-battle-shipwreck", "--map 0 --classes 0,1 --frames 60"),
    ("06-battle-stone-floe", "--map 1 --classes 1,2 --frames 60"),
    ("07-battle-ice-cavern", "--map 2 --classes 2,0 --frames 60"),
    ("08-platforms-shipwreck", "--map 0 --classes 0,1 --frames 60 --platforms"),
    ("09-platforms-stone-floe", "--map 1 --classes 1,2 --frames 60 --platforms"),
    ("10-platforms-ice-cavern", "--map 2 --classes 2,0 --frames 60 --platforms"),
    ("11-walk", "--map 0 --frames 20 --hold D,LEFT"),
    ("12-shoot", "--map 0 --frames 12 --hold LSHIFT,RSHIFT"),
    ("13-slide", "--map 0 --frames 4 --hold S,LCTRL"),
    ("14-snowball-agile", "--map 0 --classes 0,0 --frames 8 --hold S,LSHIFT"),
    ("15-gale-glide-high-jumper", "--map 0 --classes 2,2 --tap W --wait 6 --hold W --frames 10"),
    ("16-slam-heavy", "--map 0 --classes 1,1 --tap W --wait 8 --hold S,LCTRL --frames 1"),
    ("17-pause", "--screen 5"),
    ("21-how-to-play-1", "--screen 7"),
    ("22-how-to-play-2", "--screen 7 --page 2"),
    ("19-sudden-death", "--map 1 --classes 1,2 --frames 60 --banner 3"),
    ("20-low-gravity", "--map 0 --classes 0,1 --frames 60 --banner 4"),
    ("18-result", "--screen 6 --classes 0,1 --winner 1"),
]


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


def compile_design(top, extra, output, defines=()):
    BUILD.mkdir(exist_ok=True)
    cmd = [tool("iverilog"), "-g2012", "-Wall", "-Wno-timescale", "-s", top,
           "-o", str(output)] + [f"-D{d}" for d in defines] + sources(extra)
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


def frame(args):
    options = {"--frames": "30", "--hold": "", "--tap": "", "--wait": None, "--map": None,
               "--screen": None, "--page": None, "--cursor": None, "--classes": None, "--winner": None, "--banner": None,
               "--event": None, "--evwait": None, "--out": "build/frame.png"}
    defines = []
    while args:
        key = args.pop(0)
        if key == "--platforms":
            defines.append("SHOW_PLATFORMS")
            continue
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
    if options["--wait"] is not None:
        plus.append(f"+WAIT={int(options['--wait'])}")
    if options["--map"] is not None:
        plus.append(f"+MAP={int(options['--map'])}")
    if options["--screen"] is not None:
        plus.append(f"+SCREEN={int(options['--screen'])}")
    if options["--page"] is not None:
        plus.append(f"+CURSOR={int(options['--page']) - 1}")
    if options["--cursor"] is not None:
        plus.append(f"+CURSOR={int(options['--cursor'])}")
    if options["--event"] is not None:
        plus.append(f"+EVENT={int(options['--event'])}")
    if options["--evwait"] is not None:
        plus.append(f"+EVWAIT={int(options['--evwait'])}")
    if options["--banner"] is not None:
        plus.append(f"+BANNER={int(options['--banner'])}")
    if options["--winner"] is not None:
        plus.append(f"+WINNER={int(options['--winner'])}")
    if options["--classes"] is not None:
        one, two = options["--classes"].split(",")
        plus += [f"+CLASS1={int(one)}", f"+CLASS2={int(two)}"]

    output = BUILD / "tb_frame.vvp"
    compile_design("frame_dump", [ROOT / "sim" / "frame_dump.sv"], output, defines)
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
    elif command == "screens":
        for name, options in SCREENS:
            frame(options.split() + ["--out", f"docs/screens/{name}.png"])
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
