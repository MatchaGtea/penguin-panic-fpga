# งานของ Akarawit — วาดตัวละคร ปืน กระสุน และของในสนาม

> อ่านไฟล์นี้จบแล้วต้องเริ่มงานได้เลย ไม่ต้องรู้อะไรมาก่อน · branch ของคุณ: `akarawit/art-video`
>
> **ต้องทำงานบน branch `akarawit/art-video` เท่านั้น ห้ามแก้หรือ commit บน `main`** ส่งงานเข้า `main` ผ่าน Pull Request (ดูข้อ 4) · ก่อน commit ทุกครั้งเช็กด้วย `git branch --show-current`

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

คุณทำให้ของที่ขยับได้มีหน้าตา: เพนกวินพร้อมแอนิเมชัน ปืนในมือ กระสุน กล่องอาวุธ แพน้ำแข็ง และเอฟเฟกต์
**ของที่เสร็จแล้ว (lead ทำ)**: ตัวแปลงภาพ, ฉากหลัง 3 แมพ (`arena_art`), ทะเล และ ROM รูปทุกอย่าง (`sprite_art`, `gun_art`, `prop_art`)
คุณแค่ **คำนวณว่าพิกเซลจอนี้ตรงกับจุดไหนของรูป แล้วเรียก ROM และซ้อนชั้น** ใน `arena_video` ตอนนี้ตัวละครยังเป็นสี่เหลี่ยม
ลำดับความสำคัญ: 1) สไปรต์เพนกวิน + แอนิเมชัน 2) ปืนในมือ 3) กระสุน กล่อง floe 4) เอฟเฟกต์ · กล้องทำให้เหมือนเว็บแล้ว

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

- `rtl/arena_video.sv`
- `rtl/arena_camera.sv`
- `sim/tb_arena_video.sv`

**ไฟล์ที่ควรอ่าน**

- `docs/design/reference/*.png` (**หน้าตาเป้าหมาย**)
- `rtl/sprite_art.sv`, `rtl/gun_art.sv`, `rtl/prop_art.sv` (อ่านคอมเมนต์หัวไฟล์)
- `rtl/arena_art.sv` (ตัวอย่าง block ROM + palette), `tools/art_convert.py` (ภาพกลายเป็น ROM อย่างไร ใช้ตอบ Q&A)
- `rtl/penguin_pkg.sv` (`ANIM_*`, `W_*`)
- `rtl/arena_top.sv` (VGA output และ latency)
- เกมเว็บ `game.js`: `drawPenguinSprite` (~บรรทัด 4146), `getWeaponHandPos` (~1022), `renderArenaWorld` (~5229)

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

ROM ที่คุณสร้าง instance ใน `arena_video` (เจ้าของ lead ห้ามแก้ไฟล์ ถ้าต้องการรูปเพิ่มให้แจ้ง lead) ทุกตัวตอบ **หลัง input 1 clock**:

```systemverilog
module sprite_art (
    input  wire        clk,
    input  wire [1:0]  a_class,
    input  wire        a_p2,
    input  wire [2:0]  a_pose, a_frame,
    input  wire [4:0]  a_u, a_v,
    output wire        a_opaque,
    output wire [11:0] a_color,
    input  wire [1:0]  b_class,
    input  wire        b_p2,
    input  wire [2:0]  b_pose, b_frame,
    input  wire [4:0]  b_u, b_v,
    output wire        b_opaque,
    output wire [11:0] b_color
);
```

```systemverilog
module gun_art (
    input  wire        clk,
    input  wire [2:0]  a_weapon,
    input  wire        a_recoil,
    input  wire [4:0]  a_u,
    input  wire [3:0]  a_v,
    output wire        a_opaque,
    output wire [11:0] a_color,
    input  wire [2:0]  b_weapon,
    input  wire        b_recoil,
    input  wire [4:0]  b_u,
    input  wire [3:0]  b_v,
    output wire        b_opaque,
    output wire [11:0] b_color
);
```

```systemverilog
module prop_art (
    input  wire        clk,
    input  wire        parachute,
    input  wire [1:0]  frame,
    input  wire [4:0]  u,
    input  wire [5:0]  v,
    output wire        opaque,
    output wire [11:0] color
);
```

## 7. Spec

### 7.1 ระบบพิกัดและจังหวะ (อ่านก่อน)

- พิกัดโลกบอร์ด = พิกัดเว็บ x2 → **1 พิกเซลของรูปต้นฉบับ = 2 หน่วยโลก**
- stub `arena_video` แปลงจอ→โลกให้แล้ว (`world_x/world_y`) และกล้องซูมแบบเดียวกับเว็บ
- **latency 2 clock พอดี**:
  - clock 1: จาก `world_x, world_y` (ค่า **ก่อน** register แบบเดียวกับที่ `scene_x` ใช้) คำนวณ u,v แล้วต่อเข้า ROM
  - clock 2: ROM ตอบ → เลือกชั้นบนสุดที่ `opaque` → register ออก `rgb`
- **ต้องเช็กช่วงของ u,v เอง** ก่อนใช้ผล: `sprite_art` รับแค่ 5 บิตและไม่เช็กช่วง ค่าติดลบหรือเกิน 31 จะวนกลับมาอ่านผิดที่ ให้คำนวณ `in_frame` ตอน clock 1 แล้ว register ไปใช้คู่กับ `opaque` ตอน clock 2
- ROM มี 2 port: **a = P1, b = P2** ใช้ instance เดียว อย่าสร้างสองตัว (กิน block RAM เท่าตัว)

### 7.2 สไปรต์เพนกวิน

เฟรม 32x32 หันขวา วาดเทียบจุดเท้า `cx = p_x+16`, `feet = p_y+40`:

```text
k = (world_x - cx) >>> 1        m = (world_y - feet) >>> 1     (หน่วยพิกเซลรูป)
หันขวา (p_face=1):  u = k + 15      หันซ้าย: u = 14 - k
v = m + 29                          วาดเมื่อ 0 <= u,v <= 31 และ opaque
```

| `p_anim` | `pose` ของ `sprite_art` | เฟรม | เปลี่ยนเฟรมทุก (tick) |
|---|---|---|---|
| 0 idle | 0 | 4 | 10 |
| 1 run | 1 | 6 | 5 |
| 2 jump | 2 | 2 | 8 |
| 3 fall, 6 slam | 3 | 2 | 9 |
| 4 slide | 4 | 3 | 4 |
| 5 dash | 5 | 3 | 4 |
| 7 glide | 6 (double_jump) | 4 | 5 |
| `p_hurt=1` (ทับท่าอื่น) | 7 | 3 | 6 |

เฟรมต้องวนด้วยตัวนับของคุณ (เพิ่มทุก `tick`) และกลับเป็น 0 เมื่อเปลี่ยนท่า

### 7.3 ปืนในมือ (`gun_art`)

รูป 22x12 หันขวา `recoil=1` เมื่อกระสุนของคนนั้นเพิ่งออก (`shot_flash` ช่อง 0..3 = P1, 4..7 = P2)

```text
หันขวา:  u = k - handX + gripX        หันซ้าย: u = -k - 1 - handX + gripX
v = m + 10 + gripY
handX: Agile 4, Heavy 5, High Jumper 4
grip (x,y): pulse 6,8  rapid 6,8  heavy 5,8  rail 6,8  launcher 7,8  machine 6,8  shotgun 5,7
วาดเมื่อ 0 <= u <= 21 และ 0 <= v <= 11 และ opaque
```

ปืนวาดทับตัวเพนกวิน

### 7.4 กล่อง กระสุน floe เอฟเฟกต์

- กล่องบนพื้น: `prop_art` parachute=0, `u = (world_x - crate_x) >>> 1`, `v = (world_y - crate_y) >>> 1` (16x15 → 32x30 บนโลก)
- กล่องกำลังตก (`crate_falling`): parachute=1, `u = (world_x - (crate_x - 12)) >>> 1`, `v = (world_y - (crate_y - 40)) >>> 1` (28x36), frame วน 0..3 ทุก 8 tick
- กระสุน (`shot_x/y` = กลางกระสุน) วาดเป็นรูปทรง ขนาดบนโลก: Pulse 14x6 `12'h7ff`, Rapid 14x4 `12'hfd5`, Heavy 20x8 `12'hf93`, Rail 24x8 `12'h5ef`, Launcher 20x8 `12'hf63`, Machine 16x4 `12'hfc4`, Shotgun 10x6 `12'hf74`, Snowball 12x12 ขาว
- floe 52x30 หน่วยโลกที่ `(floe_x, floe_y)`: สีน้ำแข็งฟ้า มีหิมะขาวด้านบน ขอบทอง
- `p_visible=0` ไม่วาด (กะพริบตอนอมตะ) · `p_chilled` อมฟ้า · `p_shockwave`, `p_flap` = เอฟเฟกต์วาดเป็นรูปทรง

ชั้นจากล่างขึ้นบน: พื้นหลัง+ทะเล (ทำแล้ว) → floe → กล่อง → เพนกวิน → ปืน → กระสุน/เอฟเฟกต์

### 7.5 arena_camera

ทำตาม `updateCamera` ใน `game.js` แล้ว ไม่ต้องแก้ เว้นแต่เจอปัญหา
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

- `python3 sim/run.py frame --classes 0,2 --out build/a.png` แล้วเปิดดู ลองทุกคลาส
- `--hold D` ดูการเดินและหันหน้า, `--hold LSHIFT,RSHIFT` ดูปืนกับกระสุน, `--frames 5` กับ `--frames 12` ดูว่าเฟรมแอนิเมชันเปลี่ยน
- เทียบกับ `docs/design/reference/flow-06*.png`
- `tb_arena_video`: ตรวจว่า `rgb` ออกหลัง `h,v` 2 clock (ตั้งตำแหน่งผู้เล่นแล้วตรวจสีที่พิกัดรู้ค่า)

## 10. สิ่งที่ต้องส่ง — เปิด Pull Request ภายใน **พฤหัส 10 ธ.ค. 2026**

ส่ง PR แรก (แม้ยังไม่ครบ) ภายใน **อังคาร 8 ธ.ค.** เพื่อให้เจอปัญหาตอนรวมเร็วๆ

- [ ] สไปรต์ 3 คลาส x 2 สี พร้อมแอนิเมชันและหันซ้ายขวา
- [ ] ปืนในมือ
- [ ] กระสุน กล่อง floe และเอฟเฟกต์
- [ ] ภาพจาก simulation ใส่ report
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
- rtl/arena_video.sv
- rtl/arena_camera.sv
- sim/tb_arena_video.sv

Rules:
- Work only on branch akarawit/art-video. Run `git branch --show-current` before editing;
  never commit or push to main.
- Do not edit any other file. Do not change the port list of any module that
  arena_top.sv or arena_game.sv instantiates.
- SystemVerilog subset that both Icarus Verilog -g2012 and Vivado accept.
- Single 25.2 MHz clock, synchronous design, no latches, no variable division.
- Comment the code in English.
- Work in small steps. After each step run `python3 sim/run.py all` and show me
  the result. Never claim a test passed without running it.
- Explain each design decision to me, because I must answer questions about it.
Follow the specification in docs/tasks/03-akarawit.md section 7.
```

ถ้า AI ที่ใช้เปิด repo เองไม่ได้ ให้แนบไฟล์ตามรายการข้างบนเข้าไปในแชต

## 12. คำถามที่อาจโดนถามตอน Q&A (ตอบให้ได้ด้วยคำพูดตัวเอง)

- Block RAM กับ LUT ต่างกันอย่างไร ทำไม ROM อ่านช้า 1 clock?
- ทำไมใช้ ROM ตัวเดียวสอง port?
- palette ช่วยประหยัดหน่วยความจำอย่างไร คำนวณให้ดู
- จากพิกเซลจอรู้ได้อย่างไรว่าต้องอ่านจุดไหนของสไปรต์ (กลับซ้ายขวาอย่างไร)?
- ลำดับการซ้อนชั้นภาพทำเป็นฮาร์ดแวร์อย่างไร (priority mux)?
- กล้องซูมคำนวณอย่างไร?
