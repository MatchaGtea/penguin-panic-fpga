# งานของ Chaiwat — เมนู, การตั้งค่าแมตช์, อาวุธและกล่อง

> อ่านไฟล์นี้จบแล้วต้องเริ่มงานได้เลย ไม่ต้องรู้อะไรมาก่อน · branch ของคุณ: `chaiwat/menus-weapons`
>
> **ต้องทำงานบน branch `chaiwat/menus-weapons` เท่านั้น ห้ามแก้หรือ commit บน `main`** ส่งงานเข้า `main` ผ่าน Pull Request (ดูข้อ 4) · ก่อน commit ทุกครั้งเช็กด้วย `git branch --show-current`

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

คุณทำ **ตรรกะ** (ไม่ใช่ภาพ) ของ: ลำดับหน้าจอ, ผลโหวตแผนที่, และระบบอาวุธ ภาพของเมนูเป็นงานของ Pinyapad ซึ่งอ่านสัญญาณที่คุณส่งออกมา
ตอนนี้ทุกไฟล์ของคุณเป็น **stub** (ทำงานขั้นต่ำ) ให้เขียนแทนที่โดย**คง port เดิม**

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
git switch -c chaiwat/menus-weapons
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
git push -u origin chaiwat/menus-weapons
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

**ไฟล์ที่คุณเป็นเจ้าของ (แก้/สร้างได้เฉพาะรายการนี้ + `docs/report/chaiwat.md`)**

- `rtl/screen_fsm.sv`
- `rtl/arena_config.sv`
- `rtl/weapon_system.sv`
- `rtl/weapon_table.sv`
- `sim/tb_screen_fsm.sv`
- `sim/tb_weapon_system.sv`

**ไฟล์ที่ควรอ่าน**

- `rtl/penguin_pkg.sv` (ค่าคงที่ `SCR_*`, `RES_*`, `MAP_*`, `CLS_*`, `W_*`, `K_*`)
- `rtl/key_decoder.sv` (สัญญาณปุ่มที่คุณได้รับ)
- `rtl/arena_top.sv` (โมดูลของคุณต่อกับใคร)
- `legacy/knockback-arena/rtl/arena_game.sv` (บล็อกกล่องอาวุธ `crate_*` เป็นตัวอย่าง)
- เกมเว็บ `game.js`: `WEAPONS` (~บรรทัด 303), `spawnCrate` (~1294), `nextCrateDelay` (~874), `fireWeapon` (~1087), `enterMapVote`/`enterCharSelect` (~3335)

**ห้ามแก้**: ไฟล์อื่นทั้งหมด โดยเฉพาะ `rtl/penguin_pkg.sv`, `rtl/arena_top.sv`, `rtl/arena_game.sv`, `sim/run.py`, `legacy/`

## 6. Interface (ล็อกแล้ว)

ปุ่ม: `keys_held` / `keys_pressed` กว้าง 12 บิต `[5:0]`=P1, `[11:6]`=P2 ลำดับในกลุ่ม: 0 left, 1 right, 2 up, 3 down, 4 shoot, 5 dash
`keys_pressed` = การกด**ครั้งใหม่** ค้างไว้จนถึง `tick` ถัดไป → ให้อ่านตอน `tick` เท่านั้น กดค้างจะไม่เกิดการกดใหม่

```systemverilog
module screen_fsm (
    input  wire        clk,
    input  wire        reset,           // power-up: go to Title
    input  wire        tick,            // one clock per frame
    input  wire        clear_match,     // SW0: go to Map Vote
    input  wire [11:0] keys_held,
    input  wire [11:0] keys_pressed,    // new presses, valid until next tick
    input  wire        pause_pressed,
    input  wire        match_over,      // from arena_game
    input  wire [1:0]  winner,
    output logic [2:0] screen,          // penguin_pkg::SCR_*
    output wire        play_enable,     // 1 only while the battle is running
    output logic       new_match,       // one-clock pulse: reset the match
    output wire [1:0]  countdown,       // 3,2,1 then 0 = GO
    output wire [1:0]  cursor_p1, cursor_p2,   // map or class under cursor
    output wire [1:0]  ready,           // {P2, P1} has confirmed
    output wire [1:0]  result_cursor,   // penguin_pkg::RES_*
    output wire        resolve_map,     // pulse: both map votes are in
    output wire        resolve_class    // pulse: both classes are confirmed
);
```

```systemverilog
module arena_config (
    input  wire        clk,
    input  wire        reset,
    input  wire        resolve_map,     // cursors hold the two map votes
    input  wire        resolve_class,   // cursors hold the two classes
    input  wire [1:0]  cursor_p1, cursor_p2,
    output wire [1:0]  map_id,          // penguin_pkg::MAP_*
    output wire [1:0]  class_p1, class_p2    // penguin_pkg::CLS_*
);
```

```systemverilog
module weapon_system (
    input  wire        clk,
    input  wire        reset,           // reset or new match
    input  wire        tick,
    input  wire        running,         // match is advancing
    input  wire [23:0] p_x, p_y,        // {P2, P1} top-left, pixels
    input  wire [1:0]  can_pickup,      // alive and not protected
    input  wire [1:0]  respawn,         // pulse: lost a life, back to Pulse
    input  wire [1:0]  want_fire,       // wants to shoot this frame
    input  wire [5:0]  free_slots,      // {P2, P1} free bullet slots 0..4
    input  wire [9:0]  crate_spawn_x,   // from arena_maps for crate_slot
    input  wire [9:0]  crate_floor_y,
    output wire [2:0]  crate_slot,      // which spawn point to ask for
    output wire [1:0]  fire,            // combinational: a shot leaves now
    output wire [5:0]  weapon_id,       // {P2, P1}
    output wire [11:0] ammo,            // {P2, P1}, 6 bits each
    output wire        crate_visible,
    output wire        crate_falling,
    output wire [9:0]  crate_x, crate_y,
    output wire [2:0]  crate_type
);
```

```systemverilog
module weapon_table (
    input  wire [2:0]  weapon_id,
    output logic [5:0] speed,
    output logic [7:0] lifetime,
    output logic [5:0] gap,
    output logic [7:0] recoil,
    output logic [8:0] knockback,
    output logic [7:0] lift,
    output logic [5:0] percent,
    output logic [5:0] stun,
    output logic [2:0] pellets,
    output logic [5:0] capacity
);
```

## 7. Spec

### 7.1 screen_fsm

| สถานะ | ทำอะไร | ไปไหนต่อ |
|---|---|---|
| TITLE | หลัง `reset` | ผู้เล่นคนไหนกด shoot → MAP_VOTE |
| MAP_VOTE | `cursor_p1/p2` = 0..2 เลื่อนด้วย left/right ของตัวเอง, shoot = ยืนยัน (`ready` บิตของตัวเอง=1, cursor ล็อก), dash = ยกเลิก | ready ครบ → พัลส์ `resolve_map` 1 clock → CHAR_SELECT (ล้าง ready) |
| CHAR_SELECT | เหมือนกัน แต่เลือกคลาส | ready ครบ → พัลส์ `resolve_class` → COUNTDOWN |
| COUNTDOWN | พัลส์ `new_match` 1 clock ตอนเข้า, `countdown` = 3,2,1,0 ค่าละ 36 เฟรม (0 = "GO") | จบ GO → BATTLE |
| BATTLE | `play_enable`=1 (สถานะเดียวที่เป็น 1) | `pause_pressed` → PAUSE · `match_over` → RESULT |
| PAUSE | ภาพนิ่ง | `pause_pressed` → BATTLE |
| RESULT | `result_cursor` = REMATCH/CHOOSE_AGAIN/TITLE เลื่อนด้วย left/right ของใครก็ได้, shoot = ยืนยัน, ไม่รับปุ่ม 30 เฟรมแรก (กันกดโดน) | REMATCH → COUNTDOWN · CHOOSE_AGAIN → MAP_VOTE · TITLE → TITLE |

- `clear_match` (SW0 ขึ้น) = บังคับไป MAP_VOTE และล้าง ready · `reset` = TITLE
- เปลี่ยนสถานะตอน `tick` เท่านั้น เพราะ `keys_pressed` ถูกล้างหลัง tick และ `match_over` ยังเป็นค่าเก่าใน clock ถัดจาก `new_match`
- ความเสี่ยงที่เขียนไว้ใน proposal: ปุ่มที่กดค้างต้องไม่ข้ามเมนูหรือ restart ซ้ำ → ต้องมี testbench พิสูจน์ (กด, ค้าง, ปล่อย)

### 7.2 arena_config

- ตอน `resolve_map`: ถ้า `cursor_p1 == cursor_p2` → `map_id` = ค่านั้น ถ้าต่างกัน → เลือกหนึ่งในสองด้วยบิตของ **free-running counter** (นับทุก clock) โอกาส 50/50 เพราะคนกดปุ่มไม่ตรงจังหวะ 40 ns
- ตอน `resolve_class`: เก็บ `class_p1`, `class_p2`
- เก็บค่าไว้จนกว่าจะ resolve ใหม่ (Rematch ใช้ของเดิม)

### 7.3 weapon_system

- แต่ละคนมี `weapon_id` (เริ่ม Pulse=0), `ammo` (Pulse = 0 แปลว่าไม่จำกัด), cooldown
- `fire[i] = running && want_fire[i] && cooldown==0 && free_slots[i] >= pellets` ต้องเป็น **combinational** (เกมใช้ใน tick เดียวกัน) · `want_fire` คิดการกดปุ่มและ dash/slide ให้แล้ว
- ตอน `tick && running`: ถ้ายิง → cooldown = `gap - 1`, ammo ลด 1, ถ้าหมด → กลับเป็น Pulse
- `respawn[i]` → Pulse, ล้าง cooldown
- กล่องอาวุธ (มีได้ครั้งละ 1 กล่อง): กล่องแรกหลังเริ่ม 228 เฟรม, กล่องถัดไปหลังกล่องเก่าหายไป 330 + สุ่ม 0..127 เฟรม (สุ่มด้วย LFSR)
- จุดเกิด: ตั้ง `crate_slot` (0..5 สุ่ม) แล้ว `arena_maps` ตอบ `crate_spawn_x`, `crate_floor_y` ทันที · กล่องขนาด 32x30 เริ่ม `crate_y = 20` ตกลง 2 px/เฟรม จนถึง `crate_floor_y` (`crate_falling` = 1 ระหว่างตก)
- เก็บ: `can_pickup[i]` และกรอบผู้เล่น (32x40 จาก `p_x,p_y`) ซ้อนกับกรอบกล่อง (32x30) → ได้อาวุธสุ่ม 1..6 ที่ไม่ใช่อันเดิม, `ammo` = `capacity` จากตาราง · ซ้อนพร้อมกันให้ P1 ได้
- ไม่มีใครเก็บ 420 เฟรมหลังถึงพื้น → หายไป
- ตัวนับทั้งหมดเดินเฉพาะ `tick && running` (pause แล้วต้องหยุด)

### 7.4 weapon_table

มีค่าเริ่มต้นแปลงจากเกมเว็บให้แล้ว หน้าที่คุณคือลองเล่น/จำลองแล้วปรับ และอธิบายแต่ละค่าได้ ห้ามเปลี่ยนช่อง 7 (snowball) โดยไม่แจ้ง lead
การผลัก ถอย (recoil) และ % ถูกคำนวณใน game logic จากค่าตารางนี้ คุณไม่ต้องเขียนเอง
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

testbench ที่ต้องมี:
- `tb_screen_fsm`: เดินครบทุกลูกศรใน FSM, กดค้างไม่ข้ามหน้าจอ, SW0, `new_match` พัลส์ครั้งเดียว
- `tb_weapon_system`: Pulse ยิงไม่จำกัด, กล่องเกิด/ตก/เก็บ, ammo หมดกลับ Pulse, `running=0` แล้วทุกอย่างหยุด
- ดูว่ากล่องขึ้นจอ: `python3 sim/run.py frame --frames 260`

## 10. สิ่งที่ต้องส่ง — เปิด Pull Request ภายใน **พฤหัส 10 ธ.ค. 2026**

ส่ง PR แรก (แม้ยังไม่ครบ) ภายใน **อังคาร 8 ธ.ค.** เพื่อให้เจอปัญหาตอนรวมเร็วๆ

- [ ] screen_fsm ครบทุกสถานะ
- [ ] arena_config โหวต 50/50
- [ ] weapon_system + กล่อง 6 อาวุธ
- [ ] tb_screen_fsm.sv และ tb_weapon_system.sv
- [ ] `python3 sim/run.py all` ผ่านทั้งหมด
- [ ] ไม่ได้แก้ไฟล์ของคนอื่น (ดูแท็บ "Files changed" ใน PR)
- [ ] เขียนส่วนของตัวเองสำหรับ report: โมดูลทำอะไร, FSM/แผนภาพ, ปัญหาที่เจอและวิธีแก้ **พร้อมภาพ** (ใส่ใน `docs/report/<ชื่อ>.md`)

## 11. Prompt สำหรับให้ AI ช่วย (copy ทั้งก้อนไปวาง)

```text
You are helping me with my part of a university FPGA project (CPE222), a two-player
game called Penguin Panic written in SystemVerilog for the Digilent Nexys A7-100T.
I am Chaiwat. Repository: https://github.com/MatchaGtea/penguin-panic-fpga
I work on branch chaiwat/menus-weapons.

Before writing anything, read these files:
  README.md, docs/interfaces.md, docs/coding_rules.md, docs/tasks/01-chaiwat.md,
  rtl/penguin_pkg.sv, rtl/arena_top.sv, and the current versions of my files.

You may ONLY create or edit these files:
- rtl/screen_fsm.sv
- rtl/arena_config.sv
- rtl/weapon_system.sv
- rtl/weapon_table.sv
- sim/tb_screen_fsm.sv
- sim/tb_weapon_system.sv

Rules:
- Work only on branch chaiwat/menus-weapons. Run `git branch --show-current` before editing;
  never commit or push to main.
- Do not edit any other file. Do not change the port list of any module that
  arena_top.sv or arena_game.sv instantiates.
- SystemVerilog subset that both Icarus Verilog -g2012 and Vivado accept.
- Single 25.2 MHz clock, synchronous design, no latches, no variable division.
- Comment the code in English.
- Work in small steps. After each step run `python3 sim/run.py all` and show me
  the result. Never claim a test passed without running it.
- Explain each design decision to me, because I must answer questions about it.
Follow the specification in docs/tasks/01-chaiwat.md section 7.
```

ถ้า AI ที่ใช้เปิด repo เองไม่ได้ ให้แนบไฟล์ตามรายการข้างบนเข้าไปในแชต

## 12. คำถามที่อาจโดนถามตอน Q&A (ตอบให้ได้ด้วยคำพูดตัวเอง)

- วาด FSM ของเกมและอธิบายเงื่อนไขทุกเส้น
- ทำไมกดค้างแล้วเมนูไม่ข้าม?
- โหวตไม่ตรงกันสุ่มอย่างไร ทำไมถึง 50/50?
- `fire` ต่างจาก register ธรรมดาอย่างไร (combinational vs sequential)?
- LFSR คืออะไร?
- `<=` กับ `=` ต่างกันอย่างไร
