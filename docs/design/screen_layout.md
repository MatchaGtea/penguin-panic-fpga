# Penguin Panic VGA screen layout

The display is 640×480. The HUD and menus use a 320×240 grid, with one logical
pixel occupying a 2×2 VGA block. Positions below are top-left coordinates in
that grid. The arena uses a separate world coordinate system and camera.

## Battle HUD

P1 is cyan (`5ef`) on the left and P2 is coral (`f75`) on the right.
The HUD is visible during Battle, Countdown and Pause. The Pause menu covers
the HUD wherever it draws a pixel.

| Element | P1 (x, y) | P2 (x, y) | Size or alignment |
|---|---|---|---|
| Portrait frame | (4, 4) | (284, 4) | 32×32 |
| Portrait | (6, 6) | (286, 6) | 28×28, P2 mirrored |
| Team tag | (39, 5) | (265, 5) | 16×10 |
| Class name | (59, 7) | (261, 7) | P1 starts at x, P2 ends before x |
| Lives | (40, 18) | (225, 18) | Three 17×7 blocks, two-pixel gaps, lost from the center-facing end |
| Knockback | (40, 28) | (280, 28) | P1 starts at x, P2 ends before x |
| Weapon panel | (4, 207) | (258, 207) | 58×29 |
| Weapon art | (22, 210) | (276, 210) | 22×12, P2 mirrored |
| Ammo | (8, 226) | (312, 226) | P1 starts at x, P2 ends before x |
| Ammo bar | (26, 227) | (262, 227) | 32×5, fills from the outside edge |
| Dash label | (61, 205) | (227, 205) | 32×8 |
| Dash panel | (66, 213) | (232, 213) | 22×23, team-colored when ready |

The ammo count shows an infinity glyph for unlimited weapons. Knockback
thresholds are 40, 80 and 130 percent, changing the text from ice white to gold,
coral and red.

## Menus

| Screen ID | Screen | Layout |
|---|---|---|
| 0 | Title | Full-screen backdrop, 188×132 logo at (66, 4), blinking 128×17 confirm button at (96, 138) |
| 1 | Map Vote | Dimmed backdrop from P1’s hovered map, 2× title centered at y=7, 92×138 cards at x=12, 114 and 216 and y=42, 80×60 thumbnails inset 6 pixels at y=72, team cursors and ready marks at y=155–172 |
| 2 | Character Select | Dimmed backdrop from the selected map, 64×64 portraits at (26, 24) and (230, 24), 104×91 stat panels at (6, 99) and (210, 99), stage thumbnail at (120, 39), 28×28 class tiles at x=111, 146 and 181 and y=123, title centered at y=199 |
| 3 | Countdown | 8× numeral or GO centered at y=72 with a dark edge, GET READY centered at y=140 |
| 4 | Battle | Arena and HUD layers |
| 5 | Pause | Checkerboard dimming, 164×83 dialog at (78, 80), 132×20 resume button at (94, 117), Esc/P hint at y=145 |
| 6 | Result | Selected map backdrop, Match Result at (12, 8), map name pill at (210, 8), 190×112 result panel at (12, 42), stocks at y=99 and y=132, winner on the right podium at (237, 158), three 92×26 buttons at x=12, 114 and 216 and y=201 |

Two cursors can share a card or class tile. The border then uses both team
colors and the player labels have separate positions. Character Select uses
live cursors for the portraits and stats. The skill hints match the respective
keyboard controls for both players.

## VGA captures

These PNGs come from the simulated VGA pins. The combined preview and
full-size captures are tracked in [the report’s image directory](../report/img/).

![Simulated title, map vote, character select, countdown, HUD, pause, result, and both new stage overlays](../report/img/preview.png)

| Screen | Browser reference | VGA capture |
|---|---|---|
| Title | [Flow 01](reference/flow-01-title.png) | [Title](../report/img/title.png) |
| Map Vote | [Flow 03](reference/flow-03-mapvote.png) | [Both vote and ready on Stone Floe](../report/img/map-vote-ready.png) |
| Character Select | [Flow 04](reference/flow-04-charselect.png) | [High Jumper vs Heavy, both ready](../report/img/character-select-ready.png) |
| Countdown | [Flow 05](reference/flow-05-countdown.png) | [3](../report/img/countdown-3.png), [GO](../report/img/countdown-go.png) |
| Battle | [Shipwreck](reference/flow-06a-basic.png), [Stone Floe](reference/flow-06b-gaps.png), [Ice Cavern](reference/flow-06c-layers.png) | [Live HUD example](../report/img/battle-hud.png) |
| Pause | [Flow 07](reference/flow-07-paused.png) | [Pause](../report/img/pause.png) |
| Result | [Flow 08](reference/flow-08-result.png) | [P1 wins](../report/img/result-p1.png), [P2 wins](../report/img/result-p2.png), [Draw](../report/img/result-draw.png) |

### Ice Cavern camera

Both frames use the same input sequence and player positions. The wider
minimum framing keeps the outer platforms and walls visible as the players
approach one another. Platforms, players and art share the same projection.

| Before the framing fix | After the framing fix |
|---|---|
| ![Ice Cavern walls clipped at the sides](../report/img/ice-cavern-close-before.png) | ![Both Ice Cavern walls and outer platforms in view](../report/img/ice-cavern-close.png) |

To reproduce the default frames and check the geometry overlays, run from
the repository root with Icarus Verilog 13.0 on PATH.

```bash
python3 sim/run.py all
python3 sim/run.py frame --frames 1 --screen 0 --out build/pinyapad/title.png
python3 sim/run.py frame --frames 1 --screen 4 --map 1 --platforms --out build/pinyapad/stone-floe-platforms.png
python3 sim/run.py frame --frames 1 --screen 4 --map 2 --platforms --out build/pinyapad/ice-cavern-platforms.png
python3 sim/run.py frame --frames 90 --screen 4 --map 2 --hold "D,LEFT" --out build/pinyapad/ice-cavern-close.png
```

For other screens use `--screen` with the IDs above. Confirmed votes, remaining
stocks, ammo and winners in the example PNGs were supplied as simulation inputs
to show the corresponding graphics. The assignment base uses a stub
`screen_fsm`, so the captures exercise the video interface for each state.
