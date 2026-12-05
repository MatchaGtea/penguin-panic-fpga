# งานของ Akarawit — ภาพพื้นหลัง, สไปรต์, วาดสนาม และกล้อง

> อ่านไฟล์นี้จบแล้วต้องเริ่มงานได้เลย ไม่ต้องรู้อะไรมาก่อน · branch ของคุณ: `akarawit/art-video`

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
| ยิง (และยืนยันในเมนู) / dash | C / V | [ / ] |
| Pause | Esc หรือ P | Esc หรือ P |

เกมต้นแบบเล่นในเบราว์เซอร์ได้ ใช้ดูว่าควรรู้สึกอย่างไร: https://github.com/MatchaGtea/penguin-panic (เปิด `play.html`, โค้ดอยู่ใน `game.js`)

### แผนผังโมดูล

```mermaid
flowchart TD
    KB[คีย์บอร์ด USB J5] --> RX[keyboard_rx] --> DEC[key_decoder]
    CLK[arena_pixel_clock 25MHz] --> RST[reset_sync]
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

- ทั้งระบบใช้ clock เดียว `pixel_clock` 25 MHz
- `tick` = พัลส์ 1 clock ต่อเฟรม (~60 ครั้ง/วินาที) ตอนจอเริ่มช่วง vertical blank ตรรกะเกมอัปเดตเฉพาะตอน `tick`
- โมดูลวาดภาพได้ `h` (0..799), `v` (0..524) และต้องส่งสีของพิกเซลนั้นออกมา **หลังจากนั้น 2 clock พอดี**

## 2. หน้าที่ของคุณ

คุณทำให้เกมมีหน้าตา: แปลงภาพจากเกมเว็บเป็น ROM แล้ววาดฉาก, แพน้ำแข็ง, กล่อง, เพนกวิน, กระสุน ตอนนี้ `arena_video` วาดเป็นสี่เหลี่ยมสีเรียบ (ใช้ได้จริง ค่อยๆ แทนทีละอย่าง) `arena_camera` ทำงานแล้วจากดีไซน์เดิม
ลำดับความสำคัญ: 1) พื้นหลัง 3 แผนที่ 2) สไปรต์เพนกวิน + ปืนในมือ 3) `hud_art` (Pinyapad รออยู่) 4) กล่อง กระสุน floe 5) `menu_art` 6) เอฟเฟกต์ · กล้องทำให้เหมือนเว็บแล้ว

## 3. ติดตั้งเครื่องมือ (ครั้งเดียว) — ใช้ Mac หรือ Windows ก็ได้ ไม่ต้องมี Vivado และไม่ต้องมีบอร์ด

**macOS** (ติดตั้ง Homebrew จาก https://brew.sh ก่อน)

```bash
brew install git python icarus-verilog gh
```

**Windows**

1. Git: https://git-scm.com/download/win
2. Python 3: https://www.python.org/downloads/ (ติ๊ก "Add python.exe to PATH")
3. Icarus Verilog: https://bleyer.org/icarus/ (ติ๊ก "Add executable folder(s) to the user PATH") โค้ดทดสอบกับ 13.0 ส่วน installer บน Windows อาจเป็น 12 ซึ่งยังไม่ได้ทดสอบ ถ้า compile ของเดิมไม่ผ่าน ให้ส่ง error ให้ lead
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
git switch -c akarawit/art-video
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
git push -u origin akarawit/art-video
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

**ไฟล์ที่คุณเป็นเจ้าของ (แก้/สร้างได้เฉพาะรายการนี้ + `docs/report/akarawit.md`)**

- `tools/art_convert.py`
- `art/source/`
- `mem/ (ไฟล์ .mem ใหม่ของคุณ ห้ามแก้ font8x8.mem)`
- `rtl/arena_art.sv`
- `rtl/arena_video.sv`
- `rtl/arena_camera.sv`
- `rtl/hud_art.sv`
- `rtl/menu_art.sv`
- `sim/tb_arena_video.sv`

**ไฟล์ที่ควรอ่าน**

- `docs/design/reference/*.png` (**หน้าตาเป้าหมาย**)
- `art/source/README.md` และ `art/source/manifest.json`
- `legacy/knockback-arena/rtl/arena_art.sv` + `arctic_scene.mem` (ตัวอย่าง block ROM + palette ที่ใช้ได้)
- `legacy/knockback-arena/rtl/arena_video.sv` (ตัวอย่างวาดหลายชั้น)
- `rtl/penguin_pkg.sv` (`ANIM_*`, `W_*`)
- `rtl/arena_top.sv` (VGA output และ latency)

**ห้ามแก้**: ไฟล์อื่นทั้งหมด โดยเฉพาะ `rtl/penguin_pkg.sv`, `rtl/arena_top.sv`, `rtl/arena_game.sv`, `sim/run.py`, `legacy/`

## 6. Interface (ล็อกแล้ว)

```systemverilog
module arena_video (
    input  wire         clk,
    input  wire         tick,
    input  wire [9:0]   h, v,
    input  wire [1:0]   map_id,
    input  wire [1:0]   class_p1, class_p2,
    // camera
    input  wire signed [11:0] camera_x, camera_y,
    input  wire [8:0]   camera_span,    // 256 = 1:1, smaller = zoomed in
    // map geometry
    input  wire [11:0]  plat_valid,
    input  wire [143:0] plat_x0, plat_x1, plat_y,
    input  wire         has_floe,
    input  wire signed [11:0] floe_x, floe_y, floe_w,
    input  wire         has_wind,
    input  wire signed [11:0] wind_x0, wind_x1, wind_top, wind_bottom,
    // penguins, {P2, P1}
    input  wire [23:0]  p_x, p_y,
    input  wire [1:0]   p_face, p_visible, p_hurt, p_chilled, p_shockwave, p_flap,
    input  wire [5:0]   p_anim,         // penguin_pkg::ANIM_*
    // projectiles
    input  wire [95:0]  shot_x, shot_y,
    input  wire [7:0]   shot_visible, shot_flash, shot_right,
    input  wire [23:0]  shot_kind,
    // weapons and crate
    input  wire [5:0]   weapon_id,
    input  wire         crate_visible, crate_falling,
    input  wire [9:0]   crate_x, crate_y,
    input  wire [2:0]   crate_type,
    output logic [11:0] rgb
);
```

```systemverilog
module arena_camera (
    input  wire        clk,
    input  wire        reset,           // reset or new match
    input  wire        tick,            // one clock per advancing frame
    input  wire [23:0] p_x, p_y,        // {P2, P1} penguin top-left
    output logic signed [11:0] camera_x, camera_y,   // world point at centre
    output logic [8:0] camera_span      // 256 = 1:1, bigger = zoomed out
);
```

`arena_art` ใช้โดย `arena_video` เท่านั้น (คุณเป็นเจ้าของทั้งคู่) เปลี่ยน port ได้ตามใจ เพิ่มโมดูลย่อยในไฟล์ใหม่ `rtl/art_*.sv` ได้

```systemverilog
module arena_art (
    input  wire        clk,
    input  wire [1:0]  map_id,
    input  wire [8:0]  scene_x,         // 0..329 (world x / 4)
    input  wire [7:0]  scene_y,         // 0..174 (world y / 4)
    output logic [11:0] color           // valid ONE clock after the address
);
```

`hud_art` และ `menu_art` **Pinyapad เป็นคนเรียกใช้ ห้ามเปลี่ยน port** คุณเปลี่ยนไส้ในจากสีทึบเป็น ROM:

```systemverilog
module hud_art (
    input  wire        clk,
    input  wire        is_weapon,
    input  wire [2:0]  index,
    input  wire        is_p2,
    input  wire [4:0]  x, y,            // inside the picture, top-left = 0,0
    output logic       opaque,
    output logic [11:0] color
);
```

```systemverilog
module menu_art (
    input  wire        clk,
    input  wire [1:0]  kind,
    input  wire [1:0]  index,
    input  wire [7:0]  x, y,
    output logic       opaque,
    output logic [11:0] color
);
```

## 7. Spec

### 7.1 ระบบพิกัด (สำคัญที่สุด ทำให้เหมือนเว็บได้พอดี)

- พิกัดโลกบอร์ด = พิกัดเว็บ x2 → **1 พิกเซลของภาพต้นฉบับ = 2 หน่วยโลก**
- stub `arena_video` แปลงจอ→โลกให้แล้ว (`world_x/world_y`) และกล้อง (`arena_camera`) ซูมแบบเดียวกับเว็บ (`camera_span` = 256/zoom, 251..474)

### 7.2 tools/art_convert.py

- ใช้ Pillow ได้: `python3 -m pip install pillow` (commit ไฟล์ `.mem` ที่ได้ด้วย คนอื่นจะได้ไม่ต้องลง)
- ผลลัพธ์เป็นไฟล์ hex สำหรับ `$readmemh` (พื้นหลังใช้ palette เช่น 64 สี → RGB 4:4:4)

**พื้นหลัง** `stages/basic.png` (map 0), `gaps.png` (1), `layers.png` (2) ขนาด 660x350
- ภาพครอบโลก (0,0)-(1319,699) ย่อครึ่งเป็น 330x175 → address จาก `world >> 2` (stub ส่ง `scene_x, scene_y` ให้แบบนี้แล้ว)
- นอกภาพใช้สีพื้นของแผนที่: `#7b99b6`, `#66819c`, `#0e2038`
- ทะเล: world y >= 588 ผสมสีน้ำเงินเข้มทับภาพ (เว็บใช้ rgba(14,34,58,0.42) ประมาณ `(bg*9 + sea*7) >> 4`) และขีดเส้นสว่างที่ขอบน้ำ
- ถ้าภาพดูแตกเกินไปและ BRAM เหลือ ลองเก็บ 660x350 แบบ 4 บิต (924 Kb ต่อแผนที่)

**สไปรต์** `sprites/<class>-<p1|p2>-<state>.png` เฟรม 32x32 เรียงซ้าย→ขวา วาดเทียบจุดเท้า `cx = p_x+16`, `feet = p_y+40`:

```text
k = (world_x - cx) >>> 1        m = (world_y - feet) >>> 1     (หน่วยพิกเซลภาพ, ปัดลง)
หันขวา:  u = k + 15      หันซ้าย: u = 14 - k
v = m + 29               วาดเมื่อ 0 <= u,v <= 31 และพิกเซลไม่โปร่งใส
```

| `p_anim` | ไฟล์ state | เฟรม | เปลี่ยนเฟรมทุก (tick) |
|---|---|---|---|
| 0 idle | idle | 4 | 10 |
| 1 run | run | 6 | 5 |
| 2 jump | jump | 2 | 8 |
| 3 fall, 6 slam | fall | 2 | 9 |
| 4 slide | slide | 3 | 4 |
| 5 dash | dash | 3 | 4 |
| 7 glide | double_jump | 4 | 5 |
| `p_hurt=1` (ทับท่าอื่น) | hurt | 3 | 6 |

**ปืนในมือ** `weapons/*.png` ขนาด 44x12 = 2 เฟรม 22x12 (ซ้าย=ปกติ ขวา=ถีบ ใช้เมื่อ `shot_flash` ของผู้เล่นนั้น: ช่อง 0..3 = P1)
วาดทับตัวเพนกวิน เลือกตาม `weapon_id`:

```text
หันขวา:  u = k - handX + gripX        หันซ้าย: u = -k - 1 - handX + gripX
v = m + 10 + gripY
handX: Agile 4, Heavy 5, High Jumper 4
grip (x,y): pulse 6,8  rapid 6,8  heavy 5,8  rail 6,8  launcher 7,8  machine 6,8  shotgun 5,7
```

**กล่องอาวุธ** `vfx/crate_idle.png` 16x15 → บนโลก 32x30 ที่ `(crate_x, crate_y)` · ตอน `crate_falling` ใช้ `vfx/crate_parachute.png` (4 เฟรม 28x36) → บนโลก 56x72 ที่ `(crate_x-12, crate_y-40)`

**HUD / เมนู**: ขนาดและความหมายของแต่ละ input อยู่ในคอมเมนต์หัวไฟล์ `hud_art.sv`, `menu_art.sv`

### 7.3 งบ Block RAM (ความเสี่ยงใน proposal)

ชิปมีประมาณ 4,860 Kb ใช้ไม่เกิน ~3,900 Kb ค่าประมาณ:

| ของ | Kb |
|---|---|
| พื้นหลัง 330x175x6 บิต x3 | 1,040 |
| สไปรต์ 27 เฟรม x 6 ชุด x 32x32x4 บิต | 663 |
| hud_art (รูปหน้า + ปืน) | 90 |
| menu_art (thumbnail, รูปใหญ่, โลโก้, พื้น title) | 420 |

บันทึกตัวเลขจริงจาก utilization report ไว้ใน report

### 7.4 arena_video

- ชั้นจากล่างขึ้นบน: พื้นหลัง → ทะเล → floe → กล่อง → เพนกวิน → ปืน → กระสุน/เอฟเฟกต์ (ภาพพื้นหลังมีแท่นวาดไว้แล้ว เมื่อใส่ภาพจริงให้**เลิกวาดแถบแท่นสีขาว** แต่ floe ต้องวาดเพราะขยับได้: 52x30 หน่วยโลก)
- `p_visible=0` ไม่วาด (กะพริบตอนอมตะ) · `p_chilled` อมฟ้า · `p_shockwave`, `p_flap` = เอฟเฟกต์ (`vfx/shockwave.png`, `gale_gust.png`)
- เลือกเฟรมแอนิเมชันด้วยตัวนับที่เพิ่มทุก `tick`
- `shot_kind`: 0 Pulse, 1 Rapid, 2 Heavy, 3 Rail, 4 Launcher, 5 Machine, 6 Shotgun, 7 Snowball (`vfx/snowball.png`) · `shot_x/y` คือกลางกระสุน ขนาดเว็บ x2: Pulse 14x6 `#77ffff`, Rapid 14x4 `#ffdd55`, Heavy 20x8 `#ff9933`, Rail 24x8 `#55eeff`, Launcher 20x8 `#ff6633`, Machine 16x4 `#ffcc44`, Shotgun 10x6 `#ff7744`
- **latency 2 clock พอดี**: clock 1 = แปลงพิกัดจอ→โลก + คำนวณ u,v + ออก address ให้ ROM (ROM แบบ synchronous), clock 2 = เลือกสีจาก palette ซ้อนชั้น แล้ว register
- ROM แบบที่ Vivado จะใช้ block RAM:

```systemverilog
(* rom_style = "block" *) logic [5:0] image [0:57749];     // 330 x 175
initial $readmemh("scene0.mem", image);      // ชื่อไฟล์เฉยๆ ไฟล์อยู่ใน mem/
always_ff @(posedge clk) index <= image[address];
```

### 7.5 arena_camera

ทำตาม `updateCamera` ใน `game.js` แล้ว ไม่ต้องแก้ เว้นแต่เจอปัญหา
## 8. กฎการเขียนโค้ด (ฉบับเต็ม: `docs/coding_rules.md`)

- 1 ไฟล์ 1 โมดูล, clock เดียวคือ `clk` (25 MHz) ห้ามสร้าง clock ใหม่ ห้ามใช้สัญญาณอื่นเป็น clock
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

ตัวเลือก: `--hold D,[` (กดค้าง), `--tap W`, `--map 1`, `--screen 5`, `--classes 0,2`, `--out build/name.png`

เขียน testbench ใหม่ชื่อ `sim/tb_<ชื่อ>.sv` ให้ชื่อโมดูลตรงกับชื่อไฟล์ พิมพ์ข้อความที่มีคำว่า `PASS` เมื่อผ่าน และเรียก `$fatal(1, "...")` เมื่อผิด ดูตัวอย่างที่ `sim/tb_game.sv`

```bash
python3 sim/run.py tb_<ชื่อ>
```

- `python3 sim/run.py frame --map 0 --classes 0,2 --out build/a.png` แล้วเปิดดู ลองทุกแผนที่ ทุกคลาส
- `--hold D` ดูการเดิน, `--hold [` ดูกระสุน
- `tb_arena_video`: ตรวจว่า `rgb` ออกหลัง `h,v` 2 clock (เช่น ตั้งตำแหน่งผู้เล่นแล้วตรวจสีที่พิกัดรู้ค่า)

## 10. สิ่งที่ต้องส่ง — เปิด Pull Request ภายใน **พฤหัส 10 ธ.ค. 2026**

ส่ง PR แรก (แม้ยังไม่ครบ) ภายใน **อังคาร 8 ธ.ค.** เพื่อให้เจอปัญหาตอนรวมเร็วๆ

- [ ] tools/art_convert.py + mem ของพื้นหลัง 3 แผนที่
- [ ] สไปรต์ 3 คลาส x 2 สี
- [ ] arena_video ครบทุกชั้น
- [ ] ตารางใช้ Block RAM ใน report
- [ ] `python3 sim/run.py all` ผ่านทั้งหมด
- [ ] ไม่ได้แก้ไฟล์ของคนอื่น (ดูแท็บ "Files changed" ใน PR)
- [ ] เขียนส่วนของตัวเองสำหรับ report: โมดูลทำอะไร, FSM/แผนภาพ, ปัญหาที่เจอและวิธีแก้ **พร้อมภาพ** (ใส่ใน `docs/report/<ชื่อ>.md`)

## 11. Prompt สำหรับให้ AI ช่วย (copy ทั้งก้อนไปวาง)

```text
You are helping me with my part of a university FPGA project (CPE222), a two-player
game called Penguin Panic written in SystemVerilog for the Digilent Nexys A7-100T.
I am Akarawit. Repository: https://github.com/MatchaGtea/penguin-panic-fpga
I work on branch akarawit/art-video.

Before writing anything, read these files:
  README.md, docs/interfaces.md, docs/coding_rules.md, docs/tasks/03-akarawit.md,
  rtl/penguin_pkg.sv, rtl/arena_top.sv, and the current versions of my files.

You may ONLY create or edit these files:
- tools/art_convert.py
- art/source/
- mem/ (ไฟล์ .mem ใหม่ของคุณ ห้ามแก้ font8x8.mem)
- rtl/arena_art.sv
- rtl/arena_video.sv
- rtl/arena_camera.sv
- rtl/hud_art.sv
- rtl/menu_art.sv
- sim/tb_arena_video.sv

Rules:
- Do not edit any other file. Do not change the port list of any module that
  arena_top.sv or arena_game.sv instantiates.
- SystemVerilog subset that both Icarus Verilog -g2012 and Vivado accept.
- Single 25 MHz clock, synchronous design, no latches, no variable division.
- Comment the code in English.
- Work in small steps. After each step run `python3 sim/run.py all` and show me
  the result. Never claim a test passed without running it.
- Explain each design decision to me, because I must answer questions about it.
Follow the specification in docs/tasks/03-akarawit.md section 7.
```

ถ้า AI ที่ใช้เปิด repo เองไม่ได้ ให้แนบไฟล์ตามรายการข้างบนเข้าไปในแชต

## 12. คำถามที่อาจโดนถามตอน Q&A (ตอบให้ได้ด้วยคำพูดตัวเอง)

- Block RAM กับ LUT RAM ต่างกันอย่างไร ทำไม ROM อ่านช้า 1 clock?
- palette ช่วยประหยัดหน่วยความจำอย่างไร คำนวณให้ดู
- กล้องซูมคำนวณพิกัดอย่างไร (fixed point Q8)?
- ลำดับการซ้อนชั้นภาพทำเป็นฮาร์ดแวร์อย่างไร (priority mux)?
- 12-bit RGB ส่งออก VGA เป็นแอนะล็อกอย่างไร
