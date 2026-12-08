# Nexys A7-100T board test checklist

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
