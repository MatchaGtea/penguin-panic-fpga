# Arena video renderer

## What the module does

`arena_video` converts each VGA pixel into a world coordinate, requests pixels
from the background and sprite ROMs, and selects the topmost visible layer.
The renderer draws the two penguins, their held weapons, weapon crates,
projectiles, the pushable floe, and simple wind, shockwave, and flap effects.
The sprite and gun ROMs each use one dual-port instance so both players can be
drawn on the same scanline. `arena_camera` supplies the shared camera position
and zoom; it was already implemented and was not changed in this work.

Animation state advances on `tick`, not on pixel-clock cycles. Each player's
frame counter resets when the animation or hurt state changes, then wraps at
the frame count and advances at that animation's configured tick period.

## Pixel pipeline and layer order

```text
VGA h,v
  -> screen-to-world transform
  -> ROM address and in-bounds checks (clock 1)
  -> background / floe / crate / penguin / gun / projectile / effects mux
  -> registered RGB (clock 2)
```

The bounds checks travel with the ROM request because the sprite ROM address
is only five bits per axis and would wrap for out-of-frame coordinates. The
priority mux draws from back to front: background, floe, crate, penguins, guns,
projectiles, and effects.

## Verification

`sim/tb_arena_video.sv` checks that an opaque idle-frame pixel appears at the
expected screen coordinate, then checks that the same pixel becomes transparent
after ten animation ticks and reveals the background.

<!-- Simulation screenshot will be embedded here after a local frame capture. -->

## Issue found and fix

The Heavy weapon grip was configured at `(5,7)`, which placed its artwork one
source pixel too high. That grip belongs to the Shotgun. Heavy now has its own
case with grip `(5,8)`, while Shotgun remains `(5,7)`.
