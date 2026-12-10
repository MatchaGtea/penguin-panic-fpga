# Nexys A7-100T board test checklist

## Status 2026-12-10

The build with the polar surprises and the How to Play screen (`events2_arena_top.bit`, Vivado 2024.2,
WNS +2.626 ns) was programmed on the board. The lead tried it and found nothing that needs fixing.
The items below have not been ticked one by one yet.

## Status 2026-12-09

Done on the board:

- `arena_top.bit` and `kbd_test.bit` build with Vivado 2024.2, timing met (arena WNS +1.78 ns; it
  moves by about 1 ns between builds, always the physics path) and program the board (DONE high).
- kbd_test: every key lights its LED, including Left/Right Shift and Left/Right Ctrl held together.
- **Right Shift arrives as `E0 59`** from the board's USB bridge (standard PS/2 is plain `59`); the
  decoder accepts both since 2026-12-09. Read on the 7-segment display of kbd_test.
- Play-like combinations work: D W LShift + Right Up RShift, and D S LCtrl + Right Down RCtrl.
  Holding about ten keys at once makes the keyboard drop all keys (all LEDs off): a keyboard/USB
  limit, far above what a player holds.
- The game runs on the board: the LEDs walk title → map vote → character select → countdown →
  battle → pause → battle with the keyboard (section "Game without a monitor").

Not verified yet:

- **No VGA picture seen yet.** The VGA-to-HDMI adapter used had no power input; the Nexys A7 VGA
  port does not supply the 5 V such adapters take from a PC, so the monitor showed "No signal" for
  both bitstreams. Use a monitor with a VGA input, or an adapter with its own USB power cable.
- The whole game on the board (section "Integrated game" below).

Changes since the last board session:

- Shoot/dash moved to Shift/Ctrl (P1 left, P2 right) so two players stay inside the USB 6-key limit.
- Pixel clock 25.2 MHz, so the picture is 60.0 Hz instead of 59.5 Hz.
- `arena_top` now drives the LEDs (see "Game without a monitor"), and the Pause/Break key is ignored.
- kbd_test shows the last four keyboard bytes in hex on the 7-segment display, newest on the right
  (e.g. Right Ctrl held: `.. .. E0 14`).

Next steps:

1. Program `kbd_test.bit`. The monitor must not say "No signal". The screen starts **black** (no
   key code yet), which already means the VGA sync works. Press A: the screen turns red; other keys
   give other colours.
2. Program `arena_top.bit` and work through "Integrated game" (the LEDs still show the screen number
   if the picture looks wrong).
3. Compare the monitor with the simulated pictures in `docs/screens.md`. Those pictures prove the
   drawing logic, not the VGA signal itself.

## Setup

- [ ] Use the Nexys A7-100T (xc7a100tcsg324-1) and a known-good VGA monitor/cable.
- [ ] Connect the USB keyboard to host port J5.
- [ ] Confirm the board box, accessories, and labels are present before and after the session.
- [ ] Program the game bitstream built from `scripts/build.tcl`; record Vivado version and build result.
- [ ] Photograph the powered display and setup in `docs/images/`.

## Keyboard diagnostic

- [x] Build and program `build/kbd_test/kbd_test.bit` with `scripts/build_kbd_test.tcl` (2026-12-08).
- [ ] VGA sync is stable: black screen without "No signal", colour after a key press, no flicker.
- [x] Test each key alone: A, D, W, S, Left Shift, Left Ctrl, arrows, Right Shift, Right Ctrl, Esc and P.
- [x] LED[11:0] tracks held keys and returns low after release; LED[15:12] changes with the scan code.
- [x] Left/Right Shift and Left/Right Ctrl held together light LED4, LED5, LED10, LED11 (2026-12-09,
      after the `E0 59` Right Shift fix).
- [x] Move + jump + shoot for both: hold D, W, Left Shift and Right, Up, Right Shift → LED1, 2, 4,
      7, 8, 10 (2026-12-09).
- [x] Move + slide for both: hold D, S, Left Ctrl and Right, Down, Right Ctrl → LED1, 3, 5, 7, 9, 11
      (2026-12-09).
- [ ] Press Pause/Break: the 7-segment shows `E1 ..` and no LED of LED0–LED11 lights (it used to
      light LED5, P1 dash).
- Note: about ten keys held together make the keyboard drop every key (all LEDs off). That is the
  keyboard/USB limit, not the design.
- [ ] Save a clear photograph of LEDs and display in `docs/images/`.

## Game without a monitor (LEDs)

`arena_top` shows its state on the LEDs: LD11–LD0 held keys (same as kbd_test), LD12 running
(clock locked, out of reset), LD15–LD13 the screen number in binary (LD13 is the lowest bit):
0 title, 1 map vote, 2 character select, 3 countdown, 4 battle, 5 pause, 6 result, 7 how to play.

All passed on 2026-12-09:

- [x] After programming: LD12 on, LD13–LD15 off (title).
- [x] Tap Left Shift: LD13 on (1, map vote).
- [x] Tap both Shift keys together: LD14 on, LD13 off (2, character select).
- [x] Tap both Shift keys together again: LD13 and LD14 on (3, countdown), then about 2.4 s later
      only LD15 on (4, battle).
- [x] Esc: LD13 and LD15 on (5, pause). Esc again: back to 4.
- [x] In battle, keys still light LD0–LD11 while the game runs.

## Integrated game

- [ ] Stable title screen and readable image, no flicker.
- [ ] Confirm both players can use the single keyboard.
- [ ] Enter map vote and select Shipwreck, Stone Floe and Ice Cavern in separate matches.
- [ ] Select and demonstrate Agile, Heavy and High Jumper abilities.
- [ ] Check Stone Floe movement and that the rider moves with the floe.
- [ ] Check weapon crates, pickups and firing.
- [ ] Pause and resume with Esc and P.
- [ ] Finish a match; confirm winner/result screen.
- [ ] Rematch with the same map/classes; choose again; return to title.
- [ ] Toggle SW0 and confirm match reset behavior.
- [ ] Sound on the audio jack: menu blips, countdown beeps, shots, hits, ring-out whistle, result fanfare. SW1 up mutes.
- [ ] Pause menu: W/S moves, Shift picks Resume / Restart / Map select / Title; Esc still resumes.
- [ ] Hitstop and shake: a heavy hit or a ring-out freezes the game for a moment and shakes the view.
- [ ] Banners: "P1/P2 RING-OUT!", "! SUDDEN DEATH !" when both are on the last life (KB 100 %, crates sooner), "! LOW GRAVITY !" about 20 s into a match (jumps float for 8 s).
- [ ] Snow falls on Shipwreck and Stone Floe, not in the Ice Cavern.
- [ ] Title menu: W/S moves between Play and How to Play; How to Play has 2 pages (A/D) and Shift or Esc goes back.
- [ ] Orca Ambush: warning fin in the centre, then the orca leaps; a hit adds 25 %.
- [ ] Blizzard Gust: both penguins are pushed sideways for 7 s and the snow slants.
- [ ] Golden Fish: a gold crate drops; after pickup, gold shots fire faster for 8 s.
- [ ] Cracking Ice: a platform cracks, breaks, then comes back.
- [ ] Capture report images for menu, battle HUD, class ability, pause and result in `docs/images/`.

## Session record

- Date / tester: pending
- Board serial or lab identifier: pending
- Vivado version / bitstream: pending
- Keyboard make/model: pending
- Issues observed and reproductions: pending
