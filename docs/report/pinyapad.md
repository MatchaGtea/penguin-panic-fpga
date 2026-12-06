# Pinyapad — Maps, class tuning and VGA graphics

## Map geometry

`arena_maps` selects a table of world-space platform endpoints, surface heights
and one-way flags. Shipwreck has 10 platforms, Stone Floe has 8 fixed platforms
plus the pushable floe, and Ice Cavern has 7 platforms with an updraft. For each
web platform the world X and Y values are doubled. Player positions are
top-left corners, so a spawn at web position `(x, y)` is emitted as
`(2x − 16, 2y − 40)`. Platform collision uses the feet at the surface and
the drop-through flag. The signed ringout limits are −336, 1624 and 588.

Each map supplies six weapon-crate slots. A slot selects a top-left X and a
platform row. Deriving crate top Y as the surface height minus 30 keeps the
crate aligned if the platform height changes. Stone Floe alone enables the
moving floe, and Ice Cavern alone enables the wind rectangle.

[Stone Floe collision overlay](img/stone-floe-platforms.png) ·
[Ice Cavern collision overlay](img/ice-cavern-platforms.png)

During close play, the Ice Cavern camera could crop the tall side walls and
outer platforms. Its viewport now keeps the cavern in frame and applies one
coordinate transform to art, collision overlays and players.
[Before-and-after VGA captures](../design/screen_layout.md#ice-cavern-camera)

## Class tuning

| Class | Walk max | First jump | Air jump | Gravity | Max fall | Glide fall | Knockback scale | Dash cooldown |
|---|---:|---:|---:|---:|---:|---:|---:|---:|
| Agile | 65 | 106 | 101 | 4 | 141 | 141 | 17 | 81 |
| Heavy | 53 | 100 | 95 | 4 | 141 | 141 | 12 | 141 |
| High Jumper | 59 | 121 | 119 | 4 | 141 | 48 | 16 | 129 |

Movement uses sixteenths of a pixel per frame. Agile walks fastest and
recovers its dash first. Heavy takes less knockback. High Jumper jumps higher
and falls more slowly while gliding. The physics module applies these
numbers and implements the abilities.

The lower islands in Stone Floe and Ice Cavern are 128 world pixels below the
first middle platforms. A two-jump sequence tested with the actual player
physics lands both players on the middle tier for all three classes. On
Shipwreck, the same sequence lands P1 on the y=246 surface with Agile or Heavy
and on the y=178 surface with High Jumper.

## Rendering and screen flow

```mermaid
flowchart LR
    FSM["screen_fsm: state, cursors, ready"] --> Decode
    VGA["VGA h, v"] --> Decode
    Match["class, lives, knockback, ammo"] --> Decode
    Decode["Decode HUD/menu pixel addresses"] --> Read["Clock 1: read art and font ROMs, register metadata"]
    Read --> Blend["Clock 2: composite color and coverage"]
    Blend --> Mux["arena_top: menu > HUD > arena"]
    Mux --> Output["VGA pins"]
```

The screen FSM provides Title → Map Vote → Character Select → Countdown →
Battle. Battle can show Pause and resume, or show Result when the match ends.
The video module draws the graphics for the current state.

The pictures return one clock after their addresses. The renderer delays
the character column, background color, region flags and text colors by the
same edge. The second edge registers the color and coverage together. This
keeps the menu and HUD aligned with the arena and the delayed VGA sync. The
title uses two read ports of `menu_art` to read the backdrop and the
transparent logo together. Map Vote, Character Select and Result reuse the
map thumbnails as subdued full-screen backdrops. Result uses a small ROM of
winning poses for the right-side podium. The two players have separate team
sprites and both are shown in a draw.

For knockback, the HUD removes 100 for a three-digit value and subtracts
80, 40, 20 and 10 where possible. Each subtraction contributes one bit to
the tens digit. The remainder is the ones digit. The ammo display compares
`column × capacity` with `ammo × 32` to fill its 32-pixel bar. P2 shares
the edge-relative geometry with P1 while its text is positioned in normal
reading order.

![VGA simulation showing the menus, HUD and stage collision overlays](img/preview.png)

[Screen coordinates and individual VGA captures](../design/screen_layout.md)

## Verification

- `python3 sim/run.py all` passes lint and all five Icarus Verilog testbenches.
- `tb_arena_maps` checks browser-to-FPGA platform coordinates, spawn order,
  player and crate support, unused IDs, ringout limits and map features.
- The same bench runs all nine map/class jump routes through `arena_game`.
  It also verifies that both players can drop from the first raised tiers
  of Stone Floe and Ice Cavern back to their spawn platforms.
- VGA frame captures exercise the full pixel path and show the overlays
  against the arena art. Dynamic input examples include a shared map vote,
  confirmed classes, countdown, finite ammo, reduced stocks, both win outcomes
  and a draw. A framing check sampled 672 combinations of Ice Cavern camera
  position and zoom and verified that the same restriction stays off on the
  other maps.
- Vivado synthesis and board operation are pending.
