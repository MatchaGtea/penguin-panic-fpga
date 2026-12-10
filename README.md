# Penguin Panic (FPGA)

A two-player ice-arena fighting game in SystemVerilog for the **Digilent Nexys A7-100T**, with VGA output
and one USB keyboard. CPE222 Digital Electronics and Logic Design final project.

Knock your rival off the ice. Each hit raises their percentage; the higher it is, the farther they fly.
Three lives each, three maps, three penguin classes.

> **Status (10 December 2026):** the full game builds with Vivado 2024.2, meets timing (WNS +2.6 ns,
> 62 % of LUTs, 94 of 135 block RAMs) and runs on the board.

## Controls

| Action | Player 1 | Player 2 |
|---|---|---|
| Move / jump / drop | A D / W / S | Left Right / Up / Down |
| Shoot (confirm) / dash | Left Shift / Left Ctrl | Right Shift / Right Ctrl |
| Belly slide (on ground), Heavy slam (in air) | S + Left Ctrl | Down + Right Ctrl |
| Snowball (Agile) | S + Left Shift | Down + Right Shift |
| Gale flap and glide (High Jumper) | W again, hold | Up again, hold |
| Pause | Esc or P | |
| Pause menu (Resume / Restart / Map select / Title) | W S or Up Down, Shift to choose | |
| Title menu (Play / How to Play) | W S or Up Down, Shift to choose | |
| How to Play pages | A D or Left Right; Shift or Esc goes back | |

SW0 up clears the match. SW1 up mutes the sound (headphones or a powered speaker on the mono audio jack).

## Polar surprises

About 10 seconds into a battle, then every 12 to 16 seconds, one of these happens (never the same one twice in a row):

| Surprise | What it does |
|---|---|
| Orca Ambush | after a warning fin, an orca leaps across the centre gap; a hit adds 25 % and knocks you away |
| Blizzard Gust | wind pushes both penguins left or right for 7 seconds |
| Golden Fish | a gold crate drops; its owner fires twice as fast with stronger hits for 8 seconds |
| Cracking Ice | one platform cracks, breaks, then comes back |
| Low Gravity | jumps float for 8 seconds |

When both players are on their last life, Sudden Death starts: both are at 100 % or more and crates come twice as often.

## Simulate (macOS / Windows / Linux)

Needs Python 3 and [Icarus Verilog](https://steveicarus.github.io/iverilog/) (tested with 13.0; older versions untested)
(`brew install icarus-verilog`, or the Windows installer from https://bleyer.org/icarus/).
If Windows Defender blocks that installer (it did on one of our machines), install [MSYS2](https://www.msys2.org/)
and run `pacman -S mingw-w64-ucrt-x86_64-iverilog` in its terminal, then in PowerShell:
`$env:IVERILOG_DIR='C:\msys64\ucrt64\bin'; $env:PATH="$env:PATH;C:\msys64\ucrt64\bin"`
(add the folder at the end of PATH, so MSYS2's own Python does not replace yours).

```bash
python3 sim/run.py all
```

```bash
python3 sim/run.py frame --frames 30 --hold D,RSHIFT
```

The second command writes `build/frame.png`, the picture produced by the VGA pins.
`python3 sim/run.py screens` redraws every picture in `docs/screens/` (gallery: `docs/screens.md`).

## Pictures

`art/source/` holds the PNGs; `mem/*.mem` holds the ROM data made from them (already committed).
After changing a picture:

```bash
python3 tools/art_convert.py --preview
```

Backgrounds are stored at half size (330 x 175) with a 63-colour palette per map and ordered dithering;
all pictures together take about 2.5 Mb of data (71 of the FPGA's 135 block RAMs in a Yosys estimate).

## Build and run on the board

Team status, setup from `git clone`, and next steps (Thai): `docs/team_handoff.md`.

Needs Vivado with Artix-7 support (Windows or Linux), from the repository root:

```bash
vivado -mode batch -source scripts/build.tcl
```

Check `build/timing.rpt`, then program `build/arena_top.bit` with Hardware Manager, or:

```bash
vivado -mode batch -nojournal -nolog -source scripts/program.tcl -tclargs build/arena_top.bit
```

The keyboard test top (`scripts/build_kbd_test.tcl` → `build/kbd_test/kbd_test.bit`) shows held keys on
the LEDs and the last four keyboard bytes in hex on the 7-segment display. The game shows its state on the LEDs too, so it can be checked without a monitor:

| LEDs | Meaning |
|---|---|
| LD0–LD11 | held keys (P1 A D W S LShift LCtrl, P2 Left Right Up Down RShift RCtrl) |
| LD12 | running (clock locked, out of reset) |
| LD13–LD15 | screen number, LD13 lowest bit: 0 title, 1 map vote, 2 character select, 3 countdown, 4 battle, 5 pause, 6 result, 7 how to play |
 Board status and test steps: `docs/board_checklist.md`. Expected screens: `docs/screens.md`.

To work in the Vivado window instead (schematic, device view, timing):

```bash
vivado -mode batch -source scripts/create_project.tcl
```

then open `vivado/penguin_panic.xpr` and use Run Synthesis, Run Implementation and Generate Bitstream.
Connect a VGA monitor, plug a wired USB keyboard into **J5 (USB HOST)**, and keep SW0 down.

## How the modules connect

`arena_top` instantiates every block below; the smaller names inside a block are the modules it instantiates.
Only the main signals are drawn. `arena_pixel_clock`, `reset_sync` and `vga_timing` serve all blocks, and
shared constants live in `penguin_pkg`.

```mermaid
flowchart TD
    kb([USB keyboard]) --> rx[keyboard_rx] -->|scan code| dec[key_decoder]

    dec -->|keys| fsm[screen_fsm<br/>current screen]
    dec -->|keys| game
    fsm -->|cursors| cfg[arena_config<br/>map and classes]
    cfg -->|map_id| maps[arena_maps<br/>level geometry]
    cfg -->|classes| game
    fsm -->|play_enable| game
    game -->|match_over| fsm
    maps -->|platforms| game
    maps -->|crate spawn| weap

    game["arena_game<br/>─────<br/>player_physics · combat_rules · class_table<br/>projectile_system · weapon_table · floe_ctrl<br/>match_events · orca_event · crack_ice"]
    weap["weapon_system<br/>─────<br/>weapon_table"]
    game -->|want_fire| weap
    weap -->|fire, weapon| game

    game -->|positions| cam[arena_camera]
    cam -->|camera| world
    game -->|players, shots| world
    weap -->|crate| world
    game -->|lives, percent| hud
    fsm -->|screen| menu
    game -->|blizzard| snow[snow_overlay]
    game -->|sound events| snd[sound_fx]

    world["arena_video<br/>─────<br/>arena_art · sprite_art · gun_art<br/>prop_art · orca_art"]
    hud["hud_video<br/>─────<br/>hud_art · font_rom · weapon_table"]
    menu["menu_video<br/>─────<br/>menu_art · hud_art · font_rom"]

    menu --> mix{{"arena_top pixel select<br/>menu > HUD > snow > world"}}
    hud --> mix
    snow --> mix
    world --> mix
    mix --> vga([VGA monitor])
    snd --> jack([Audio jack])
```

## Layout

| Folder | Content |
|---|---|
| `rtl/` | the design, one module per file; top is `arena_top.sv` |
| `sim/` | testbenches and `run.py` |
| `mem/` | ROM contents (font, pictures) |
| `constr/`, `scripts/` | pin constraints, Vivado build |
| `art/source/` | pictures to be converted into ROMs |
| `docs/design/reference/` | screenshots of the browser game: the look the board version aims for |
| `docs/` | [interfaces](docs/interfaces.md), [coding rules](docs/coding_rules.md), [work split](docs/tasks/) |
| `legacy/` | the team's earlier one-player board prototype, not part of this build |

## Team

| Member | Responsibility |
|---|---|
| Pannatorn | lead; game logic, keyboard, integration |
| Pinyapad | game design, maps, classes, HUD and menu graphics |
| Chaiwat | menu flow, map/class selection, weapons and crates |
| Akarawit | penguin, weapon and effect drawing, camera |
| Korn | verification and board testing |

## References

- Penguin Panic browser game (the team's own prototype; game values and art come from it):
  https://github.com/MatchaGtea/penguin-panic
- Gun Mayhem (inspiration for the knock-off-the-platform rules): https://www.y8.com/games/gun_mayhem
- Digilent Nexys A7 Reference Manual (VGA timing, USB HID / PS/2):
  https://digilent.com/reference/programmable-logic/nexys-a7/reference-manual
- Digilent master constraints: https://github.com/Digilent/digilent-xdc

The font in `tools/make_font.py` was drawn for this project. AI coding assistants were used while
writing the code.
