# งานของ Pinyapad — แผนที่, ค่าคลาส, HUD และภาพเมนู

> อ่านไฟล์นี้จบแล้วต้องเริ่มงานได้เลย ไม่ต้องรู้อะไรมาก่อน · branch ของคุณ: `pinyapad/maps-hud-menus`

## 1. ภาพรวมโปรเจกต์ (ทุกคนต้องเข้าใจทั้งระบบ กรรมการถามได้ทุกคน)

**Penguin Panic** เกม 2 ผู้เล่นบนบอร์ด FPGA **Digilent Nexys A7-100T** (ชิป xc7a100tcsg324-1) เขียนด้วย SystemVerilog
วิชา CPE222 Digital Electronics and Logic Design

- เพนกวิน 2 ตัวบนลานน้ำแข็ง คนละ 3 ชีวิต
- โดนยิงแล้ว **เปอร์เซ็นต์ (%)** ข้างชื่อเพิ่มขึ้น ยิ่งสูง ครั้งต่อไปยิ่งกระเด็นไกล
- ตกออกนอกฉาก = เสีย 1 ชีวิต คนสุดท้ายที่เหลือชีวิตชนะ
- โหวตเลือก 1 จาก 3 แผนที่ (Shipwreck, Stone Floe, Ice Cavern) แล้วเลือกเพนกวิน 1 จาก 3 คลาส
- คลาส: **Agile** ปาก้อนหิมะ (Down+ยิง) · **Heavy** กระแทกจากอากาศ (Down+dash) · **High Jumper** กระโดดครั้งที่ 2 สะท้อนกระสุน และกดค้างเพื่อร่อน
- ทุกคลาส belly slide ได้ (Down+dash บนพื้น) ใน Stone Floe ใช้ดันแพน้ำแข็งได้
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

- `rtl/penguin_pkg.sv`
- `rtl/font_rom.sv` (ฟอนต์ 8x8 เฉพาะตัวพิมพ์ใหญ่ ตัวเลข และสัญลักษณ์)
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
    output logic [9:0]  crate_floor_y     // crate top when resting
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
    output logic       menu_on,         // 1 = this pixel belongs to a menu
    output logic [11:0] rgb
);
```

## 7. Spec

### 7.1 arena_maps

พิกัดเป็น "พิกเซลโลก" (จอแสดง 0..639 x 0..479 ตอนกล้องไม่ซูม) แกน y ชี้ลง
**แปลงจากเกมเว็บ** (ใช้สูตรเดียวกับ Akarawit เพื่อให้ภาพกับแท่นตรงกัน):

```text
world_x = (web_x - 330) * 9 / 5 + 320
world_y = (web_y - 170) * 9 / 5 + 240
```

ตัวอย่าง: แท่น `{ x1: 166, x2: 291, y: 179, oneWay: false }` → `{1'b0, 12'd25, 12'd250, 12'd256}` (คำนวณด้วยมือ/สคริปต์แล้วใส่ค่าคงที่ ห้ามหารในวงจร)
ค่าติดลบใส่แบบ `-12'sd6`

- `platform_row(map, n)` คืน `{drop_through, x0, x1, surface_y}` · `oneWay: true` → `drop_through = 1` · ปัจจุบัน stub ไม่สนใจ `map` ให้เปลี่ยนเป็น `case ({map, n})`
- สูงสุด 12 แท่นต่อแผนที่ (Shipwreck มี 10, Stone Floe 8, Ice Cavern 7)
- `spawn_x/spawn_y` = มุม**ซ้ายบน**ของเพนกวิน 32x40 ({P2, P1}) → `x = จุดเกิด - 16`, `y = ผิวแท่น - 40` ต้องอยู่บนแท่นจริง (ใช้ทั้งตอนเริ่มและเกิดใหม่)
- ขอบตกฉาก: เริ่มจาก `kill_left=-96`, `kill_right=704`, `kill_bottom=512` (เทียบกับมุมซ้ายบนของผู้เล่น)
- **Stone Floe เท่านั้น**: `has_floe=1`, จาก `PUSH_FLOE_CFG` (~บรรทัด 835) แปลงแล้วได้ประมาณ `floe_start_x=297`, `floe_min_x=266`, `floe_max_x=327`, `floe_w=47`, `floe_y=371` (ต้องเท่ากับผิวเกาะหินล่าง ตรวจเองอีกครั้ง: ปลาย floe ต้องชิดขอบเกาะทั้งสองฝั่ง)
- **Ice Cavern เท่านั้น**: `has_wind=1` โซนกลางฉาก จากเว็บ: x = 300..360, y = 94..258 (แปลงด้วยสูตรข้างบน) โซนตรวจจากจุด**กลางตัว**ผู้เล่น
- จุดกล่องอาวุธ: `crate_slot` 0..5 → `crate_spawn_x` และ `crate_floor_y` = ผิวแท่น - 20 (ต่างกันตามแผนที่ด้วย)

### 7.2 class_table

หน่วยความเร็ว = 1/16 พิกเซลต่อเฟรม ค่าแปลงจากเกมเว็บ (จุดเริ่มต้น ปรับได้):

| | walk_max | jump_vel | air_jump_vel | gravity | max_fall | glide_fall | kb_scale | dash_cooldown |
|---|---|---|---|---|---|---|---|---|
| Agile | 65 | 106 | 101 | 4 | 141 | 141 | 17 | 81 |
| Heavy | 53 | 100 | 95 | 4 | 141 | 141 | 12 | 141 |
| High Jumper | 59 | 121 | 119 | 4 | 141 | 48 | 16 | 129 |

หลังเปลี่ยนแผนที่ ต้องตรวจว่ากระโดด (สูง ≈ jump_vel² / (32 × gravity) พิกเซล) ขึ้นแท่นถัดไปได้

### 7.3 hud_video

- วาดในแถบบน 40 พิกเซล: P1 ซ้าย, P2 ขวา: จำนวนชีวิต (3 ช่อง), % ของตัวเอง, ชื่อปืน + กระสุน (`ammo` = 0 แปลว่าไม่จำกัด), สัญลักษณ์ dash พร้อมใช้
- สี %: 0..39 ขาว `12'hfff`, 40..79 ทอง `12'hfd5`, 80..129 ส้ม `12'hf75`, 130+ แดง `12'hf34`
- แปลง % (0..180) เป็นเลข 3 หลักโดย**ไม่ใช้หาร**: หลักร้อย = `p >= 100`, หลักสิบใช้การเปรียบเทียบ/ลบเป็นขั้น
- ซ่อน HUD (`hud_on=0`) ใน TITLE, MAP_VOTE, CHAR_SELECT

### 7.4 menu_video

| screen | วาดอะไร | พื้นหลัง |
|---|---|---|
| TITLE | ชื่อ PENGUIN PANIC, "PRESS C OR [" (กะพริบด้วย `tick`) | ทึบทั้งจอ (`menu_on=1` ทุกพิกเซล) |
| MAP_VOTE | 3 ช่องแผนที่ + กรอบ `cursor_p1/p2` สองสี + READY | ทึบ |
| CHAR_SELECT | 3 คลาส + ชื่อสกิล + กรอบ cursor + READY | ทึบ |
| COUNTDOWN | 3, 2, 1, GO ตัวใหญ่กลางจอ | โปร่ง (เห็นสนาม) |
| BATTLE | ไม่วาด | |
| PAUSE | PAUSE (มีแล้วใน stub) | โปร่ง |
| RESULT | ผู้ชนะ (`winner`: 1=P1, 2=P2, 3=DRAW) + REMATCH / CHOOSE AGAIN / TITLE ตาม `result_cursor` | โปร่ง |

**จังหวะ 2 clock (สำคัญที่สุด)**: ดูตัวอย่างใน stub `menu_video.sv`: clock 1 เลือกตัวอักษรจาก `h,v` แล้ว `font_rom` อ่าน, clock 2 เลือกบิตแล้ว register สีออก ใช้ `font_rom` ตัวเดียวแล้วเลือกตัวอักษรตามบริเวณจอ
ข้อความคงที่เขียนแบบ `localparam [8*13-1:0] TITLE_TEXT = "PENGUIN PANIC";` ตัวที่ i = `TITLE_TEXT[8*(12-i) +: 8]`
ขยายตัวอักษรด้วยการตัดบิตล่างของพิกัด (x2, x4, x8 เท่านั้น)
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

- `tb_arena_maps`: ทุกแผนที่ จุดเกิดต้องอยู่บนผิวแท่นจริง, `x0 < x1`, จุดกล่องอยู่เหนือแท่น, floe อยู่ในช่วง min..max
- ดูภาพแต่ละแผนที่: `python3 sim/run.py frame --map 1 --out build/map1.png` (stub วาดแท่นเป็นแถบขาว)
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
- Do not edit any other file. Do not change the port list of any module that
  arena_top.sv or arena_game.sv instantiates.
- SystemVerilog subset that both Icarus Verilog -g2012 and Vivado accept.
- Single 25 MHz clock, synchronous design, no latches, no variable division.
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
