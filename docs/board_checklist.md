# Nexys A7-100T board test checklist

## Status 2026-12-08

Done on the board:

- `arena_top.bit` and `kbd_test.bit` build with Vivado 2024.2, timing met (arena WNS +3.03 ns) and
  program the board (DONE high).
- kbd_test: every key lights its LED, including Left/Right Shift and Left/Right Ctrl held together.

Not verified yet:

- **No VGA picture seen yet.** The VGA-to-HDMI adapter used had no power input; the Nexys A7 VGA
  port does not supply the 5 V such adapters take from a PC, so the monitor showed "No signal" for
  both bitstreams. Use a monitor with a VGA input, or an adapter with its own USB power cable.
- The whole game on the board (section "Integrated game" below).

Changes since the last board session:

- Shoot/dash moved to Shift/Ctrl (P1 left, P2 right) so two players stay inside the USB 6-key limit.
- Pixel clock 25.2 MHz, so the picture is 60.0 Hz instead of 59.5 Hz.

Next steps:

1. Program `kbd_test.bit`: the screen should show a solid colour that changes with the keys.
2. Program `arena_top.bit` and work through "Integrated game".
3. Compare the monitor with the simulated pictures in `docs/screens.md`. Those pictures prove the
   drawing logic, not the VGA signal itself.

## Setup

- [ ] Use the Nexys A7-100T (xc7a100tcsg324-1) and a known-good VGA monitor/cable.
- [ ] Connect the USB keyboard to host port J5.
- [ ] Confirm the board box, accessories, and labels are present before and after the session.
- [ ] Program the game bitstream built from `scripts/build.tcl`; record Vivado version and build result.
- [ ] Photograph the powered display and setup in `docs/images/`.

## Keyboard diagnostic

- [ ] Build and program `build/kbd_test/kbd_test.bit` with `scripts/build_kbd_test.tcl`.
- [ ] VGA sync is stable and the diagnostic screen does not flicker.
- [ ] Test each key alone: A, D, W, S, Left Shift, Left Ctrl, arrows, Right Shift, Right Ctrl, Esc and P.
- [ ] LED[11:0] tracks held keys and returns low after release; LED[15:12] changes with the scan code.
- [ ] Test simultaneous P1/P2 inputs (left/right, jump, shoot/dash: six held keys).
- [ ] Record any missing key combination; suggest moving affected bindings to Ctrl/Shift for lead review.
- [ ] Save a clear photograph of LEDs and display in `docs/images/`.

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
- [ ] Capture report images for menu, battle HUD, class ability, pause and result in `docs/images/`.

## Session record

- Date / tester: pending
- Board serial or lab identifier: pending
- Vivado version / bitstream: pending
- Keyboard make/model: pending
- Issues observed and reproductions: pending
