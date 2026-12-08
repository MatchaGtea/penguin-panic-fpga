# งานของ Pinyapad — แผนที่, ค่าคลาส, HUD และภาพเมนู

> อ่านไฟล์นี้จบแล้วต้องเริ่มงานได้เลย ไม่ต้องรู้อะไรมาก่อน · branch ของคุณ: `pinyapad/maps-hud-menus`
>
> **ต้องทำงานบน branch `pinyapad/maps-hud-menus` เท่านั้น ห้ามแก้หรือ commit บน `main`** ส่งงานเข้า `main` ผ่าน Pull Request (ดูข้อ 4) · ก่อน commit ทุกครั้งเช็กด้วย `git branch --show-current`

## 1. ภาพรวมโปรเจกต์ (ทุกคนต้องเข้าใจทั้งระบบ กรรมการถามได้ทุกคน)

**Penguin Panic** เกม 2 ผู้เล่นบนบอร์ด FPGA **Digilent Nexys A7-100T** (ชิป xc7a100tcsg324-1) เขียนด้วย SystemVerilog
วิชา CPE222 Digital Electronics and Logic Design

- เพนกวิน 2 ตัวบนลานน้ำแข็ง คนละ 3 ชีวิต
- โดนยิงแล้ว **เปอร์เซ็นต์ (%)** ข้างชื่อเพิ่มขึ้น ยิ่งสูง ครั้งต่อไปยิ่งกระเด็นไกล
- ตกออกนอกฉาก = เสีย 1 ชีวิต คนสุดท้ายที่เหลือชีวิตชนะ
- โหวตเลือก 1 จาก 3 แผนที่ (Shipwreck, Stone Floe, Ice Cavern) แล้วเลือกเพนกวิน 1 จาก 3 คลาส
- คลาส: **Agile** ปาก้อนหิมะ (Down+ยิง) · **Heavy** กระแทกจากอากาศ (Down+dash) · **High Jumper** กระโดดครั้งที่ 2 สะท้อนกระสุน และกดค้างเพื่อร่อน
- ทุกคลาส belly slide ได้ (Down+dash บนพื้น) ใน Stone Floe ใช้ดันแพน้ำแข็งได้
- **หน้าตาเป้าหมาย = เกมเว็บ** ดูภาพทุกหน้าจอใน `docs/design/reference/` (flow-01 ถึง flow-08) ถ้าข้อความกับภาพขัดกันเรื่องหน้าตา ให้ถาม lead
- **พิกัด**: โลกของบอร์ด = พิกัดในเว็บ **x2** ตรงๆ ส่วนจอ VGA 640x480 = canvas 320x240 ของเว็บ x2
- จอ VGA 640x480 ~60 Hz, คีย์บอร์ด USB ตัวเดียวเสียบช่อง J5, SW0 = ล้างแมตช์

| ปุ่ม | P1 | P2 |
|---|---|---|
| เดิน / กระโดด / ลง | A D / W / S | ← → / ↑ / ↓ |
| ยิง (และยืนยันในเมนู) / dash | Left Shift / Left Ctrl | Right Shift / Right Ctrl |
| Pause | Esc หรือ P | Esc หรือ P |

เกมต้นแบบเล่นในเบราว์เซอร์ได้ ใช้ดูว่าควรรู้สึกอย่างไร: https://github.com/MatchaGtea/penguin-panic (เปิด `play.html`, โค้ดอยู่ใน `game.js`)

### แผนผังโมดูล

```mermaid
flowchart TD
    KB[คีย์บอร์ด USB J5] --> RX[keyboard_rx] --> DEC[key_decoder]
    CLK[arena_pixel_clock 25.2MHz] --> RST[reset_sync]
    DEC --> FSM[screen_fsm]
    DEC --> GAME[arena_game]
    FSM -- cursor/resolve --> CFG[arena_config]
    CFG -- map_id --> MAPS[arena_maps]
    CFG -- class --> GAME
    MAPS -- แท่น/จุดเกิด --> GAME
    FSM -- play_enable/new_match --> GAME
    GAME <-- fire/ammo --> WPN[weapon_system + weapon_table]
    GAME --> CAM[arena_camera] --> VID[arena_video + arena_art]
    GAME --> VID
    GAME --> HUD[hud_video]
    FSM --> MENU[menu_video]
    VGA[vga_timing h,v,tick] --> VID & HUD & MENU
    VID & HUD & MENU --> TOP[arena_top mux: menu > hud > world] --> MON[จอ VGA]
```

ภายใน `arena_game`: `player_physics` x2 (มี `class_table`), `projectile_system`, `combat_rules`, `floe_ctrl`

### หน้าจอ (FSM ใน screen_fsm)

```mermaid
stateDiagram-v2
    [*] --> TITLE
    TITLE --> MAP_VOTE: กดยืนยัน
    MAP_VOTE --> CHAR_SELECT: โหวตครบ 2 คน
    CHAR_SELECT --> COUNTDOWN: เลือกครบ 2 คน
    COUNTDOWN --> BATTLE: 3,2,1,GO
    BATTLE --> PAUSE: Esc/P
    PAUSE --> BATTLE: Esc/P
    BATTLE --> RESULT: ชีวิตสุดท้ายหมด
    RESULT --> COUNTDOWN: Rematch (แผนที่/คลาสเดิม)
    RESULT --> MAP_VOTE: Choose Again
    RESULT --> TITLE: Title
```

### หลักการเวลา

- ทั้งระบบใช้ clock เดียว `pixel_clock` 25.2 MHz
- `tick` = พัลส์ 1 clock ต่อเฟรม (~60 ครั้ง/วินาที) ตอนจอเริ่มช่วง vertical blank ตรรกะเกมอัปเดตเฉพาะตอน `tick`
- โมดูลวาดภาพได้ `h` (0..799), `v` (0..524) และต้องส่งสีของพิกเซลนั้นออกมา **หลังจากนั้น 2 clock พอดี**

## 2. หน้าที่ของคุณ

คุณเป็นคนออกแบบเกมและหน้าตา: ตำแหน่งแท่นของ 3 แผนที่, ค่าการเคลื่อนที่ของ 3 คลาส, แถบ HUD และหน้าจอเมนูทั้งหมด
ส่วนพื้นหลัง/สไปรต์เป็นงานของ Akarawit ส่วนลำดับหน้าจอเป็นงานของ Chaiwat (คุณแค่วาดตามสัญญาณที่เขาส่ง)

## 3. ติดตั้งเครื่องมือ (ครั้งเดียว) — ใช้ Mac หรือ Windows ก็ได้ ไม่ต้องมี Vivado และไม่ต้องมีบอร์ด

**macOS** (ติดตั้ง Homebrew จาก https://brew.sh ก่อน)

```bash
brew install git python icarus-verilog gh
```

**Windows**

1. Git: https://git-scm.com/download/win
2. Python 3: https://www.python.org/downloads/ (ติ๊ก "Add python.exe to PATH")
3. Icarus Verilog: https://bleyer.org/icarus/ (ติ๊ก "Add executable folder(s) to the user PATH") โค้ดทดสอบกับ 13.0 ส่วน installer บน Windows อาจเป็น 12 ซึ่งยังไม่ได้ทดสอบ ถ้า compile ของเดิมไม่ผ่าน ให้ส่ง error ให้ lead
   ถ้า Windows Defender บล็อก installer นี้: ติดตั้ง MSYS2 (https://www.msys2.org/) แล้วรัน `pacman -S mingw-w64-ucrt-x86_64-iverilog` จากนั้นใน PowerShell ตั้ง `$env:IVERILOG_DIR='C:\msys64\ucrt64\bin'` และเพิ่ม `C:\msys64\ucrt64\bin` ไว้**ท้าย** PATH (ถ้าใส่ไว้หน้า python ของ MSYS2 จะมาแทน python ของเรา)
4. ปิดแล้วเปิดเทอร์มินัลใหม่ ในคำสั่งต่อจากนี้ใช้ `python` แทน `python3`

**ทั้งสองระบบ (แนะนำ)**: VS Code + extension "Verilog-HDL/SystemVerilog" และ GTKWave หรือ Surfer (https://surfer-project.org) ไว้ดู waveform

เช็กว่าติดตั้งสำเร็จ:

```bash
iverilog -V
```

## 4. Git ทีละขั้น

1. สมัคร GitHub แล้วส่ง username ให้ Pannatorn (lead) → กดรับ invite ในอีเมลหรือที่ https://github.com/MatchaGtea/penguin-panic-fpga/invitations
2. ดึงโค้ดลงเครื่อง

```bash
git clone https://github.com/MatchaGtea/penguin-panic-fpga.git
```

```bash
cd penguin-panic-fpga
```

3. สร้าง branch ของตัวเอง (ทำครั้งเดียว)

```bash
git switch -c pinyapad/maps-hud-menus
```

4. ตรวจว่าของเดิมรันผ่านก่อนแก้อะไร

```bash
python3 sim/run.py all
```

5. ทำงานเป็นช่วงสั้นๆ แล้ว commit บ่อยๆ

```bash
git add -A
```

```bash
git commit -m "อธิบายสั้นๆ ว่าทำอะไร"
```

```bash
git push -u origin pinyapad/maps-hud-menus
```

6. เมื่อเสร็จ เปิดหน้า repo บน GitHub → **Compare & pull request** → base = `main` → เขียนว่าทำอะไร ทดสอบอย่างไร แนบรูป

ห้าม push เข้า `main` โดยตรง และห้าม `git push --force` ถ้า `main` มีการอัปเดตระหว่างทาง:

```bash
git fetch origin
```

```bash
git merge origin/main
```

## 5. ไฟล์

**ไฟล์ที่คุณเป็นเจ้าของ (แก้/สร้างได้เฉพาะรายการนี้ + `docs/report/pinyapad.md`)**

- `rtl/arena_maps.sv`
- `rtl/class_table.sv`
- `rtl/hud_video.sv`
- `rtl/menu_video.sv`
- `sim/tb_arena_maps.sv`
- `docs/design/screen_layout.md`

**ไฟล์ที่ควรอ่าน**

- `docs/design/reference/*.png` (**หน้าตาเป้าหมาย** เปิดดูก่อนเริ่ม)
- `rtl/penguin_pkg.sv`
- `rtl/font_rom.sv` (ฟอนต์ 8x8: ตัวพิมพ์ใหญ่ ตัวเลข สัญลักษณ์)
- `rtl/hud_art.sv`, `rtl/menu_art.sv` (ROM รูปภาพที่ lead ทำเสร็จแล้ว คุณเรียกใช้)
- `rtl/player_physics.sv` (แท่นและค่าคลาสถูกใช้อย่างไร)
- `rtl/arena_video.sv` (พิกัดโลก)
- เกมเว็บ `game.js`: `CLASSES` (~บรรทัด 235), `STAGES` (~367), `kbPctColor` (~1047), `renderHud` (~5593), `renderMapVote` (~4816), `renderCharSelect` (~5020), `renderResult` (~5892)

**ห้ามแก้**: ไฟล์อื่นทั้งหมด โดยเฉพาะ `rtl/penguin_pkg.sv`, `rtl/arena_top.sv`, `rtl/arena_game.sv`, `sim/run.py`, `legacy/`

## 6. Interface (ล็อกแล้ว)

```systemverilog
module arena_maps (
    input  wire [1:0]   map_id,
    // up to 12 platforms; a platform is a horizontal surface
    output wire [11:0]  plat_valid,
    output wire [11:0]  plat_drop,        // 1 = can jump up / drop through
    output wire [143:0] plat_x0, plat_x1, // left and right end, 12 bits each
    output wire [143:0] plat_y,           // surface height (feet stand here)
    output logic [23:0] spawn_x, spawn_y, // {P2, P1} penguin TOP-LEFT
    output logic signed [11:0] kill_left, kill_right, kill_bottom,
    // pushable floe (Stone Floe only)
    output logic        has_floe,
    output logic signed [11:0] floe_start_x, floe_min_x, floe_max_x, floe_y, floe_w,
    // rising wind (Ice Cavern only)
    output logic        has_wind,
    output logic signed [11:0] wind_x0, wind_x1, wind_top, wind_bottom,
    // weapon crate spawn points
    input  wire [2:0]   crate_slot,
    output logic [9:0]  crate_spawn_x,
    output logic [9:0]  crate_floor_y     // crate top when resting (32 x 30)
);
```

```systemverilog
module class_table (
    input  wire [1:0]  class_id,          // 0 Agile, 1 Heavy, 2 High Jumper
    output logic [7:0] walk_max,
    output logic [7:0] jump_vel,
    output logic [7:0] air_jump_vel,
    output logic [3:0] gravity,
    output logic [7:0] max_fall,
    output logic [7:0] glide_fall,        // max fall while holding jump
    output logic [5:0] kb_scale,          // 16 = normal, less = heavier
    output logic [7:0] dash_cooldown      // frames
);
```

```systemverilog
module hud_video (
    input  wire        clk,
    input  wire        tick,
    input  wire [9:0]  h, v,
    input  wire [2:0]  screen,
    input  wire [1:0]  class_p1, class_p2,
    input  wire [3:0]  p_lives,         // {P2, P1}, 2 bits each, 0..3
    input  wire [15:0] p_percent,       // {P2, P1}, 8 bits each, 0..180
    input  wire [1:0]  p_dash_ready, p_skill_ready,
    input  wire [5:0]  weapon_id,       // {P2, P1}
    input  wire [11:0] ammo,            // {P2, P1}, 6 bits each, 0 = unlimited
    output wire        hud_on,          // 1 = this pixel belongs to the HUD
    output wire [11:0] rgb
);
```

```systemverilog
module menu_video (
    input  wire        clk,
    input  wire        tick,
    input  wire [9:0]  h, v,
    input  wire [2:0]  screen,          // penguin_pkg::SCR_*
    input  wire [1:0]  countdown,
    input  wire [1:0]  cursor_p1, cursor_p2,
    input  wire [1:0]  ready,
    input  wire [1:0]  result_cursor,
    input  wire [1:0]  map_id,
    input  wire [1:0]  class_p1, class_p2,
    input  wire [1:0]  winner,
    input  wire [3:0]  p_lives,         // {P2, P1}, for the result screen
    output logic       menu_on,         // 1 = this pixel belongs to a menu
    output logic [11:0] rgb
);
```

ROM รูปภาพ (**เสร็จแล้ว มีรูปจริง** เจ้าของ lead คุณสร้าง instance ใน hud_video / menu_video ได้เลย ผลลัพธ์ออกหลัง input 1 clock · `opaque=0` คือไม่ต้องวาดพิกเซลนั้น):

```systemverilog
module hud_art (
    input  wire        clk,
    input  wire        is_weapon,
    input  wire [2:0]  index,
    input  wire        is_p2,
    input  wire [4:0]  x, y,            // inside the picture, top-left = 0,0
    output wire        opaque,
    output wire [11:0] color
);
```

```systemverilog
module menu_art (
    input  wire        clk,
    input  wire [1:0]  kind,
    input  wire [1:0]  index,
    input  wire [7:0]  x, y,
    output wire        opaque,
    output wire [11:0] color,
    input  wire [7:0]  bg_x, bg_y,   // พื้นหน้า Title: 0..159, 0..119
    output wire [11:0] bg_color
);
```

`bg_x, bg_y → bg_color` เป็นช่องอ่านที่สองสำหรับภาพพื้นหน้า Title โดยเฉพาะ (ภาพเดียวกับ kind 3, ทึบทุกจุด, ช้า 1 clock เท่ากัน) ใช้คู่กับ kind 2 เพื่อวาดโลโก้ทับพื้นได้ด้วย instance เดียว · บนจอ VGA ต่อ `bg_x = h[9:2]`, `bg_y = v[9:2]`

## 7. Spec

### 7.1 arena_maps

พิกัดโลก = **พิกัดเว็บ x2 ตรงๆ** ไม่มีการเลื่อนหรือย่ออย่างอื่น แกน y ชี้ลง

ตัวอย่าง: แท่นในเว็บ `{ x1: 166, x2: 291, y: 179, oneWay: false }` → `{1'b0, 12'd332, 12'd582, 12'd358}`

**Shipwreck ใส่ให้ครบแล้วใน stub** (ใช้เป็นตัวอย่าง) ภาพพื้นหลังทั้ง 3 แมพใส่ในเกมแล้วและมีแท่นวาดอยู่ในภาพ ถ้าตัวเลขตรง x2 เพนกวินจะยืนตรงกับภาพพอดี
ตรวจด้วย `python3 sim/run.py frame --map 1 --platforms` เส้นสีม่วงคือแท่นของคุณ ต้องทับพื้นในภาพ
คุณเพิ่ม Stone Floe (`id: 'gaps'`) และ Ice Cavern (`id: 'layers'`) จาก `STAGES` ใน `game.js`

- `platform_row(map, n)` คืน `{drop_through, x0, x1, surface_y}` · `oneWay: true` → `drop_through = 1` · ปัจจุบัน stub ไม่สนใจ `map` ให้เปลี่ยนเป็น `case ({map, n})`
- สูงสุด 12 แท่นต่อแผนที่ (Shipwreck 10, Stone Floe 8, Ice Cavern 7)
- `spawn_x/spawn_y` = มุม**ซ้ายบน**ของเพนกวิน 32x40 ({P2, P1}) → `x = 2*web_x - 16`, `y = 2*web_y - 40` · Stone Floe และ Ice Cavern: x = 444 / 844, y = 446
- ขอบตกฉาก (เทียบกับมุมซ้ายบนของผู้เล่น): `kill_left=-336`, `kill_right=1624`, `kill_bottom=588` (ใส่ไว้แล้ว)
- **Stone Floe เท่านั้น**: `has_floe=1`, `floe_start_x=634`, `floe_min_x=600`, `floe_max_x=668`, `floe_w=52`, `floe_y=486`
- **Ice Cavern เท่านั้น**: `has_wind=1`, `wind_x0=600`, `wind_x1=720`, `wind_top=188`, `wind_bottom=516` (ตรวจจากจุดกลางตัวผู้เล่น)
- จุดกล่องอาวุธ: `crate_slot` 0..5 → `crate_spawn_x` และ `crate_floor_y` = ผิวแท่น - 30 (กล่อง 32x30, ต่างกันตามแผนที่)

### 7.2 class_table

หน่วยความเร็ว = 1/16 พิกเซลต่อเฟรม ค่าแปลงจากเกมเว็บ (จุดเริ่มต้น ปรับได้):

| | walk_max | jump_vel | air_jump_vel | gravity | max_fall | glide_fall | kb_scale | dash_cooldown |
|---|---|---|---|---|---|---|---|---|
| Agile | 65 | 106 | 101 | 4 | 141 | 141 | 17 | 81 |
| Heavy | 53 | 100 | 95 | 4 | 141 | 141 | 12 | 141 |
| High Jumper | 59 | 121 | 119 | 4 | 141 | 48 | 16 | 129 |

หลังเปลี่ยนแผนที่ ต้องตรวจว่ากระโดด (สูง ≈ jump_vel² / (32 × gravity) พิกเซล) ขึ้นแท่นถัดไปได้

### 7.3 hud_video — ทำตาม `docs/design/reference/flow-06*.png`

ออกแบบบนตาราง **320x240** เหมือนเว็บ: `x = h[9:1]`, `y = v[8:1]` (1 จุด = 2x2 พิกเซล VGA) ตัวเลขข้างล่างมาจาก `renderHud` และ `renderWeaponDashHud` ใน `game.js`

| องค์ประกอบ | P1 (ซ้าย) x,y | ขนาด | P2 (ขวา) |
|---|---|---|---|
| กรอบรูปหน้า | 4,4 | 32x32 ขอบสีทีม | x=284 |
| รูปหน้า (`hud_art` is_weapon=0, index=คลาส) | 6,6 | 28x28 | x=286 กลับซ้ายขวา |
| ป้าย "P1"/"P2" พื้นสีทีม | 39,5 | 16x10 | x=265 |
| ชื่อคลาส | 59,7 | | ชิดขวาจบที่ x=261 |
| หลอดชีวิต 3 ช่อง | 40,18 | ช่องละ 17x7 เว้น 2 | x=225..279 (หมดจากฝั่งซ้ายก่อน) |
| "KB 46%" / "46% KB" | 40,28 | | ชิดขวาจบที่ x=280 |
| กล่องปืน | 4,207 | 58x29 | x=258 |
| รูปปืน (`hud_art` is_weapon=1, index=weapon_id) | กล่อง+18, +3 | 22x12 | กลับซ้ายขวา |
| จำนวนกระสุน (`#` = ∞) | กล่อง+4, +19 | | ชิดขวา |
| หลอดกระสุน | กล่อง+22, +20 | 32x5 | กล่อง+4 เติมจากขวา |
| "DASH" | กลางกล่อง dash, 205 | | |
| กล่อง dash (สว่างเมื่อ `p_dash_ready`) มีลูกศร `>` / `<` | 66,213 | 22x23 | x=232 |

- สี (RGB444): P1 `12'h5ef`, P2 `12'hf75`, พื้นกล่อง `12'h012`, ชีวิต `12'h4d6`
- สี %: 0..39 `12'heff`, 40..79 `12'hfd5`, 80..129 `12'hf75`, 130+ `12'hf34`
- แปลง % (0..180) เป็นเลขโดย**ไม่ใช้หาร**: หลักร้อย = `p >= 100`, หลักสิบใช้การเปรียบเทียบ/ลบเป็นขั้น
- หลอดกระสุน: instance `weapon_table` เพื่ออ่าน `capacity` แล้วเทียบแบบคูณ `col*capacity < ammo*32` (ไม่หาร)
- ฟอนต์ของเราตัวละ 8 จุด (เว็บ 6) ข้อความจะกว้างกว่าเล็กน้อย ปรับ x ได้ · สัญลักษณ์พิเศษ `#` ∞, `*` ลูกศรลง, `^` ลูกศรขึ้น
- ซ่อน HUD (`hud_on=0`) ใน TITLE, MAP_VOTE, CHAR_SELECT, RESULT

### 7.4 menu_video — ทำตาม `docs/design/reference/`

พิกัดตาราง 320x240 เช่นกัน (ภาพอ้างอิง 640x480 → หาร 2)

| screen | ภาพอ้างอิง | องค์ประกอบ |
|---|---|---|
| TITLE | flow-01 | พื้นจาก `bg_color` ของ `menu_art` + โลโก้ kind 2 (188x132 ที่ 66,4) ทับเมื่อ `opaque` + ปุ่มฟ้า "PRESS SHIFT" ที่ 96,138 ขนาด 128x17 กะพริบ · บอร์ดมีแค่ 2 ผู้เล่น ไม่ต้องมีเมนู 1P/Settings |
| MAP_VOTE | flow-03 | หัวข้อ "MAP VOTE" ใหญ่ · การ์ด 92x138 สามใบที่ x=12,114,216 y=42 · "STAGE n", ชื่อ SHIPWRECK / STONE FLOE / ICE CAVERN · thumbnail kind 0 (80x60) ที่การ์ด+6,y=72 · ป้าย ICE DECK / PUSH FLOE / ICE FALLS · ตัวชี้ P1 ฟ้า, P2 ส้ม, READY |
| CHAR_SELECT | flow-04 | รูปใหญ่ kind 1 (64x64) ซ้าย=P1 ขวา=P2 · ช่องเลือก 28x28 สามช่อง (ใช้ `hud_art` รูปหน้า) กลางจอ y=123 · หลอด SPD/JMP/WT 5 ช่อง: Agile 5,3,2 · Heavy 2,2,5 · High Jumper 3,5,2 · สกิล: "*+SHIFT SNOW", "IN AIR: SLAM", "X2 GALE FLAP", ทุกคลาส "*+CTRL SLIDE" · thumbnail แผนที่ที่ได้ · "CHARACTER SELECT" ล่างจอ · ไม่ต้องมีช่อง "?" |
| COUNTDOWN | flow-05 | เลข 3,2,1 ใหญ่ (x8) กลางจอ y=72, "GO!" เมื่อ 0 · "GET READY!" ที่ y=140 · โปร่ง |
| BATTLE | | ไม่วาด |
| PAUSE | flow-07 | กล่องกลางจอ "PAUSED" + ปุ่ม "RESUME" (บอร์ดมีแค่ resume ด้วย Esc/P) ทำพื้นมืดแบบตารางหมากรุกได้: `menu_on = (h[0]^v[0])` สีดำ นอกกล่อง |
| RESULT | flow-08 | "MATCH RESULT" ซ้ายบน, ชื่อแผนที่ขวาบน · กรอบ "P1 WINS!" / "P2 WINS!" / "DRAW" (`winner` 1/2/3) · ชีวิตที่เหลือจาก `p_lives` · "AGILE VS HEAVY" · ปุ่ม REMATCH / CHOOSE AGAIN / TITLE เรียงแนวนอนที่ y≈176 ตาม `result_cursor` (โพเดียมไม่บังคับ) |

ลำดับความสำคัญ: 1) ข้อความ+กรอบ+cursor ครบทุกหน้า 2) ใส่รูปจาก `menu_art` 3) ตกแต่ง

**จังหวะ 2 clock (สำคัญที่สุด)**: ดูตัวอย่างใน stub `menu_video.sv`: clock 1 เลือกตัวอักษรจาก `h,v` แล้ว `font_rom` / ROM รูปอ่าน, clock 2 เลือกบิตหรือสีแล้ว register ออก ใช้ ROM อย่างละตัวแล้วเลือก address ตามบริเวณจอ
ข้อความคงที่เขียนแบบ `localparam [8*13-1:0] TITLE_TEXT = "PENGUIN PANIC";` ตัวที่ i = `TITLE_TEXT[8*(12-i) +: 8]`
ขยายตัวอักษรด้วยการตัดบิตล่างของพิกัด (x2, x4, x8 เท่านั้น)
## 8. กฎการเขียนโค้ด (ฉบับเต็ม: `docs/coding_rules.md`)

- 1 ไฟล์ 1 โมดูล, clock เดียวคือ `clk` (25.2 MHz) ห้ามสร้าง clock ใหม่ ห้ามใช้สัญญาณอื่นเป็น clock
- `always_ff @(posedge clk)` ใช้ `<=` · `always_comb` ใช้ `=` และกำหนดค่าเริ่มต้นให้ครบทุกเส้นทาง (ห้ามเกิด latch)
- ห้ามใช้ `/` หรือ `%` กับตัวแปร (หาร 2^n ใช้ shift) ห้ามใช้ `#delay` ในไฟล์ `rtl/`
- port ห้ามเป็น array แบบ unpacked ให้ใช้ vector ยาว เช่น `p_x[i*12 +: 12]` (บิตล่าง = P1)
- ใช้ค่าคงที่จาก `penguin_pkg` โดยเขียน `import penguin_pkg::*;` **ภายใน** โมดูล ถ้าจะส่งค่าคงที่เข้า port ของโมดูลลูก ให้ตั้ง `localparam` ก่อน (Icarus จะสร้าง wire ลอยให้เงียบๆ)
- ห้ามตั้งชื่อชนคำสงวน SystemVerilog เช่น `inside`, `before`, `clocking`, `expect`
- คอมเมนต์ภาษาอังกฤษ อธิบายว่าบล็อกนั้นทำอะไรและทำไม (คะแนน HDL quality 25%)
- ห้ามเปลี่ยนชื่อ/ความกว้าง port ของโมดูลที่ lead ต่อไว้ ถ้าจำเป็นจริง แจ้ง lead ก่อน

## 9. วิธีทดสอบ

```bash
python3 sim/run.py lint
```

```bash
python3 sim/run.py all
```

ดูภาพหน้าจอจริงจากวงจร (ได้ไฟล์ `build/frame.png`):

```bash
python3 sim/run.py frame --frames 30
```

ตัวเลือก: `--hold D,RSHIFT` (กดค้าง), `--tap W`, `--map 1`, `--screen 5`, `--classes 0,2`, `--out build/name.png`

เขียน testbench ใหม่ชื่อ `sim/tb_<ชื่อ>.sv` ให้ชื่อโมดูลตรงกับชื่อไฟล์ พิมพ์ข้อความที่มีคำว่า `PASS` เมื่อผ่าน และเรียก `$fatal(1, "...")` เมื่อผิด ดูตัวอย่างที่ `sim/tb_game.sv`

```bash
python3 sim/run.py tb_<ชื่อ>
```

- `tb_arena_maps`: ทุกแผนที่ จุดเกิดต้องอยู่บนผิวแท่นจริง, `x0 < x1`, จุดกล่องอยู่เหนือแท่น, floe อยู่ในช่วง min..max
- ดูแท่นเทียบกับภาพ: `python3 sim/run.py frame --map 1 --platforms --out build/map1.png`
- ดูภาพเมนู: `python3 sim/run.py frame --screen 0 --frames 1` (เปลี่ยนเลข 0..6) ค่า cursor/winner ใน stub FSM เป็น 0 ถ้าอยากลองค่าอื่นให้เขียน testbench ของตัวเองหรือแก้ stub ชั่วคราว**โดยไม่ commit**
- ใส่ภาพที่ได้ใน `docs/design/screen_layout.md` พร้อมพิกัดของแต่ละองค์ประกอบ

## 10. สิ่งที่ต้องส่ง — เปิด Pull Request ภายใน **พฤหัส 10 ธ.ค. 2026**

ส่ง PR แรก (แม้ยังไม่ครบ) ภายใน **อังคาร 8 ธ.ค.** เพื่อให้เจอปัญหาตอนรวมเร็วๆ

- [ ] arena_maps ครบ 3 แผนที่ + floe + wind
- [ ] class_table 3 คลาส
- [ ] hud_video
- [ ] menu_video ครบทุกหน้า
- [ ] tb_arena_maps.sv และ docs/design/screen_layout.md
- [ ] `python3 sim/run.py all` ผ่านทั้งหมด
- [ ] ไม่ได้แก้ไฟล์ของคนอื่น (ดูแท็บ "Files changed" ใน PR)
- [ ] เขียนส่วนของตัวเองสำหรับ report: โมดูลทำอะไร, FSM/แผนภาพ, ปัญหาที่เจอและวิธีแก้ **พร้อมภาพ** (ใส่ใน `docs/report/<ชื่อ>.md`)

## 11. Prompt สำหรับให้ AI ช่วย (copy ทั้งก้อนไปวาง)

```text
You are helping me with my part of a university FPGA project (CPE222), a two-player
game called Penguin Panic written in SystemVerilog for the Digilent Nexys A7-100T.
I am Pinyapad. Repository: https://github.com/MatchaGtea/penguin-panic-fpga
I work on branch pinyapad/maps-hud-menus.

Before writing anything, read these files:
  README.md, docs/interfaces.md, docs/coding_rules.md, docs/tasks/02-pinyapad.md,
  rtl/penguin_pkg.sv, rtl/arena_top.sv, and the current versions of my files.

You may ONLY create or edit these files:
- rtl/arena_maps.sv
- rtl/class_table.sv
- rtl/hud_video.sv
- rtl/menu_video.sv
- sim/tb_arena_maps.sv
- docs/design/screen_layout.md

Rules:
- Work only on branch pinyapad/maps-hud-menus. Run `git branch --show-current` before editing;
  never commit or push to main.
- Do not edit any other file. Do not change the port list of any module that
  arena_top.sv or arena_game.sv instantiates.
- SystemVerilog subset that both Icarus Verilog -g2012 and Vivado accept.
- Single 25.2 MHz clock, synchronous design, no latches, no variable division.
- Comment the code in English.
- Work in small steps. After each step run `python3 sim/run.py all` and show me
  the result. Never claim a test passed without running it.
- Explain each design decision to me, because I must answer questions about it.
Follow the specification in docs/tasks/02-pinyapad.md section 7.
```

ถ้า AI ที่ใช้เปิด repo เองไม่ได้ ให้แนบไฟล์ตามรายการข้างบนเข้าไปในแชต

## 12. คำถามที่อาจโดนถามตอน Q&A (ตอบให้ได้ด้วยคำพูดตัวเอง)

- VGA 640x480 มี timing อย่างไร `h,v` ถึง 799/524 เพราะอะไร?
- ตัวอักษรบนจอมาจากไหน (font ROM)?
- ทำไมต้องมี latency 2 clock ที่ตรงกัน?
- แปลงเลขเป็นทศนิยมโดยไม่หารอย่างไร?
- ชนแท่นตรวจอย่างไร (one-way platform)?
- สามคลาสต่างกันที่อะไร และออกแบบเพื่ออะไร?
