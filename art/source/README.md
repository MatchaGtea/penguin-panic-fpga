# Source art

Copied from the team's browser game, https://github.com/MatchaGtea/penguin-panic (folder `assets/`).

- `stages/basic.png` = Shipwreck, `stages/gaps.png` = Stone Floe, `stages/layers.png` = Ice Cavern (660 x 350)
- `sprites/<class>-<p1|p2>-<state>.png` = penguin sprite strips, 32 x 32 per frame, frames left to right
- `manifest.json` = frame counts and timing

The board does not read these files. `tools/art_convert.py` turns them into `mem/*.mem`.
