# Expected screens (simulation)

Every picture below is drawn by the real design (`arena_top`) in Icarus, pixel by pixel from the VGA
pins, so this is what the monitor should show. Use it to compare against the board.

Redraw all of them after a change (about 30 minutes):

```bash
python sim/run.py screens
```

One picture with your own options: `python sim/run.py frame --map 1 --hold D,LSHIFT --out build/x.png`
(see the top of `sim/run.py`).

Notes:

- These prove the drawing logic, not the VGA signal itself (cable, monitor timing).
- Menu screens marked *forced* are drawn by forcing the screen after the battle has started, so their
  numbers are sample data: the countdown shows "GO!". The result uses `--winner 1` so it shows a finished match.

| # | Simulation | Design reference | Options |
|---|---|---|---|
| 1 Title (PLAY / HOW TO PLAY) | ![](screens/01-title.png) | ![](design/reference/flow-01-title.png) | `--screen 0` (add `--cursor 1` to highlight HOW TO PLAY) |
| 2 Map vote | ![](screens/02-map-vote.png) | ![](design/reference/flow-03-mapvote.png) | `--screen 1` (forced) |
| 3 Character select | ![](screens/03-char-select.png) | ![](design/reference/flow-04-charselect.png) | `--screen 2` (forced) |
| 4 Countdown | ![](screens/04-countdown.png) | ![](design/reference/flow-05-countdown.png) | `--screen 3` (forced, shows GO!) |
| 5 Battle, Shipwreck | ![](screens/05-battle-shipwreck.png) | ![](design/reference/flow-06a-basic.png) | `--map 0 --classes 0,1 --frames 60` |
| 6 Battle, Stone Floe | ![](screens/06-battle-stone-floe.png) | | `--map 1 --classes 1,2 --frames 60` |
| 7 Battle, Ice Cavern | ![](screens/07-battle-ice-cavern.png) | | `--map 2 --classes 2,0 --frames 60` |
| 8 Collision surfaces, Shipwreck | ![](screens/08-platforms-shipwreck.png) | | same as 5 + `--platforms` |
| 9 Collision surfaces, Stone Floe | ![](screens/09-platforms-stone-floe.png) | | same as 6 + `--platforms` |
| 10 Collision surfaces, Ice Cavern | ![](screens/10-platforms-ice-cavern.png) | | same as 7 + `--platforms` |
| 11 Walk (P1 right, P2 left) | ![](screens/11-walk.png) | | `--map 0 --frames 20 --hold D,LEFT` |
| 12 Shoot (both Shift) | ![](screens/12-shoot.png) | | `--map 0 --frames 12 --hold LSHIFT,RSHIFT` |
| 13 Belly slide (S + Left Ctrl) | ![](screens/13-slide.png) | | `--map 0 --frames 4 --hold S,LCTRL` |
| 14 Snowball, Agile (S + Left Shift) | ![](screens/14-snowball-agile.png) | | `--map 0 --classes 0,0 --frames 8 --hold S,LSHIFT` |
| 15 Gale flap and glide, High Jumper (W again, hold) | ![](screens/15-gale-glide-high-jumper.png) | | `--map 0 --classes 2,2 --tap W --wait 6 --hold W --frames 10` |
| 16 Slam, Heavy (S + Left Ctrl in the air) | ![](screens/16-slam-heavy.png) | | `--map 0 --classes 1,1 --tap W --wait 8 --hold S,LCTRL --frames 1` |
| 17 Pause | ![](screens/17-pause.png) | ![](design/reference/flow-07-paused.png) | `--screen 5` (forced) |
| 18 Result | ![](screens/18-result.png) | ![](design/reference/flow-08-result.png) | `--screen 6 --classes 0,1 --winner 1` (forced P1 win) |
| 19 Sudden death banner (both on the last life) | ![](screens/19-sudden-death.png) | | `--map 1 --classes 1,2 --frames 60 --banner 3` |
| 20 Low Gravity banner (polar surprise) | ![](screens/20-low-gravity.png) | | `--map 0 --classes 0,1 --frames 60 --banner 4` |
| 21 How to Play, page 1 (controls and skills) | ![](screens/21-how-to-play-1.png) | | `--screen 7` (forced) |
| 22 How to Play, page 2 (guns and surprises) | ![](screens/22-how-to-play-2.png) | | `--screen 7 --page 2` (forced) |
| 23 Orca Ambush, warning fin | ![](screens/23-orca-warning.png) | | `--map 1 --classes 0,1 --frames 40 --event 0 --evwait 30` |
| 24 Orca Ambush, the leap | ![](screens/24-orca-leap.png) | | `--map 0 --classes 0,1 --frames 40 --event 0 --evwait 85` |
| 25 Blizzard Gust | ![](screens/25-blizzard.png) | | `--map 1 --classes 0,1 --frames 40 --event 1 --evwait 60` |
| 26 Golden Fish, gold crate | ![](screens/26-golden-fish.png) | | `--map 2 --classes 0,1 --frames 40 --event 2 --evwait 70` |
| 27 Cracking Ice, a platform cracking | ![](screens/27-cracking-ice.png) | | `--map 1 --classes 0,1 --frames 40 --event 3 --evwait 40` |
| 28 Cracking Ice, the platform broken | ![](screens/28-ice-broken.png) | | `--map 1 --classes 0,1 --frames 40 --event 3 --evwait 110` |
| 29 Ring-out banner | ![](screens/29-ring-out.png) | | `--map 0 --classes 0,1 --frames 60 --banner 1` |

`--wait N` waits N frames between the taps and the holds, so a move can start in the air.
`--banner N` forces a battle banner (1/2 ring-out, 3 sudden death, 4 low gravity).
`--event N` starts a real polar surprise (0 orca, 1 blizzard, 2 golden fish, 3 cracking ice, 4 low gravity);
`--evwait N` waits N frames after it before the picture.
`--page N` picks the How to Play page (1 or 2) with `--screen 7`; `--cursor N` forces the shared menu cursor (title item 0/1).

Snow falls on Shipwreck and Stone Floe (not inside the Ice Cavern), so battle pictures there show
white dots that move from frame to frame.

Without a monitor, the game LEDs show the same screens as numbers: LD15–LD13 = screen (0 title,
1 map vote, 2 character select, 3 countdown, 4 battle, 5 pause, 6 result, 7 how to play), LD12 = running,
LD11–LD0 = held keys. See `docs/board_checklist.md`.
