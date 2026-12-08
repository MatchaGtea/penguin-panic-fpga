# Verification test plan

Run simulations from the repository root with `python3 sim/run.py all`. “Actual” records the current simulation result; board results remain pending until the Nexys A7-100T is available.

| Test | Method | Expected result | Actual result | Evidence |
|---|---|---|---|---|
| PS/2 valid scan byte | Simulation, `tb_keyboard_rx` | One `scan_valid`, correct byte | PASS | `sim/tb_keyboard_rx.sv` |
| PS/2 parity and stop errors | Simulation, `tb_keyboard_rx` | Invalid frames discarded | PASS | `sim/tb_keyboard_rx.sv` |
| PS/2 short clock glitch | Simulation, `tb_keyboard_rx` | No scan byte generated | PASS | `sim/tb_keyboard_rx.sv` |
| PS/2 incomplete-frame recovery | Simulation, `tb_keyboard_rx` | Valid byte accepted after >2 ms idle | PASS | `sim/tb_keyboard_rx.sv` |
| Key mapping, taps, repeat, pause, six simultaneous keys | Simulation, `tb_key_decoder` | Correct held/pressed behavior | PASS | `sim/tb_key_decoder.sv` |
| Full-top keyboard and pause smoke scenarios | Simulation, `tb_game_scenarios` | Six keys reach decoded state; pause/resume works after reaching battle | PASS on current stub; rerun after FSM merge | `build/tb_game_scenarios.vcd` (generated locally) |
| VGA visible area and sync timing | Simulation, `tb_vga_timing` | 640×480 visible, 800×525 total; HS low at h=656..751, VS low at v=490..491 | PASS | `sim/tb_vga_timing.sv` |
| Maps, platforms, spawns, class routes | Simulation | Existing checks pass | PASS | `sim/tb_arena_maps.sv` |
| Game mechanics and match lifecycle | Simulation, `tb_game` | Movement, classes, weapons, knockback, lives and rematch pass | PASS | `sim/tb_game.sv` |
| Keyboard LEDs and VGA diagnostic | FPGA board, `kbd_test_top` | LED[11:0] follows held keys; LED[15:12] shows last scan nibble | Pending board | `rtl/debug/kbd_test_top.sv` |
| Integrated game board demo | FPGA board | Checklist scenarios behave as expected | Pending board | `docs/board_checklist.md` |

## Current simulation run

Command: `python3 sim/run.py all`  
Result: PASS, lint plus 8/8 testbenches.  
Board tests and captured board photographs have not yet been performed.

## Captures

Full-top simulation waveform is generated at `build/tb_game_scenarios.vcd` when the bench runs; it is not committed. Board evidence will be added after the hardware session; never mark an unrun board test as passed.
