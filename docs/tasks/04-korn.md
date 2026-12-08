# งานของ Korn — ทดสอบด้วย simulation และทดสอบบนบอร์ด

> อ่านไฟล์นี้จบแล้วต้องเริ่มงานได้เลย ไม่ต้องรู้อะไรมาก่อน · branch ของคุณ: `korn/verification`
>
> **ต้องทำงานบน branch `korn/verification` เท่านั้น ห้ามแก้หรือ commit บน `main`** ส่งงานเข้า `main` ผ่าน Pull Request (ดูข้อ 4) · ก่อน commit ทุกครั้งเช็กด้วย `git branch --show-current`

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

คุณคือคนหาบั๊ก: เขียน testbench, ทำวงจรทดสอบคีย์บอร์ดบนบอร์ด, เขียนแผนทดสอบและ checklist แล้วทดสอบเกมจริงตอนรวมงาน
คะแนน Verification & Problem Solving (10%) และภาพประกอบใน report ส่วนใหญ่มาจากงานคุณ
เมื่อเจอบั๊กในไฟล์คนอื่น **อย่าแก้เอง** ให้เปิด GitHub Issue: ขั้นตอนทำซ้ำ, ผลที่ได้, ผลที่ควรได้, ภาพ แล้ว assign เจ้าของไฟล์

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
git switch -c korn/verification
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
git push -u origin korn/verification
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

**ไฟล์ที่คุณเป็นเจ้าของ (แก้/สร้างได้เฉพาะรายการนี้ + `docs/report/korn.md`)**

- `sim/tb_keyboard_rx.sv`
- `sim/tb_key_decoder.sv`
- `sim/tb_vga_timing.sv`
- `sim/tb_game_scenarios.sv`
- `rtl/debug/kbd_test_top.sv`
- `constr/kbd_test.xdc`
- `scripts/build_kbd_test.tcl`
- `docs/test_plan.md`
- `docs/board_checklist.md`
- `docs/images/`

**ไฟล์ที่ควรอ่าน**

- `rtl/keyboard_rx.sv`, `rtl/key_decoder.sv`, `rtl/vga_timing.sv`
- `sim/ps2_keyboard.svh` (task ส่งปุ่มแบบ PS/2)
- `sim/frame_dump.sv` (วิธีรันทั้งระบบและข้ามเฟรมให้เร็ว)
- `sim/tb_game.sv` (ตัวอย่าง testbench กติกาเกม ของ lead ห้ามแก้)
- `constr/nexys_a7_100t.xdc`, `scripts/build.tcl`
- proposal หน้า 3 (ตาราง Expected board demo) และหน้า 7 (ความเสี่ยง)

**ห้ามแก้**: ไฟล์อื่นทั้งหมด โดยเฉพาะ `rtl/penguin_pkg.sv`, `rtl/arena_top.sv`, `rtl/arena_game.sv`, `sim/run.py`, `legacy/`

## 6. Interface ที่ต้องรู้

```systemverilog
module keyboard_rx (
    input  wire        clk,         // 25.2 MHz
    input  wire        reset,
    input  wire        ps2_clk,
    input  wire        ps2_data,
    output logic [7:0] scan_code,
    output logic       scan_valid   // one clock when scan_code is new
);
```

```systemverilog
module key_decoder (
    input  wire         clk,
    input  wire         reset,
    input  wire         tick,
    input  wire  [7:0]  scan_code,
    input  wire         scan_valid,
    output logic [11:0] held,
    output logic [11:0] pressed,
    output logic        pause_pressed
);
```

```systemverilog
module arena_top (
    input  wire        CLK100MHZ,
    input  wire [0:0]  SW,
    input  wire        PS2_CLK, PS2_DATA,     // USB keyboard on J5
    output logic [3:0] VGA_R, VGA_G, VGA_B,
    output logic       VGA_HS, VGA_VS
);
```

## 7. Spec

### 7.1 Testbench

- `tb_keyboard_rx` (ใหม่): ไบต์ถูกต้อง, parity ผิดต้องทิ้ง, stop bit ผิดต้องทิ้ง, สัญญาณรบกวนสั้นๆ บน `ps2_clk` ต้องไม่นับ, เฟรมขาดกลางทางแล้วฟื้นภายใน ~2 ms
- `tb_key_decoder`, `tb_vga_timing`: มีรุ่นเริ่มต้นแล้ว **ต่อยอด** เช่น ตรวจตำแหน่ง sync (hsync `h`=656..751, vsync `v`=490..491)
- `tb_game_scenarios` (ใหม่): รัน `arena_top` ทั้งตัว ส่งปุ่มด้วย `ps2_press/ps2_release` และข้ามเฟรมด้วย `skip_frame` แบบใน `frame_dump.sv` ไล่ตาม 10 แถวของตาราง Expected board demo อ่านผลผ่าน hierarchical name เช่น `dut.p_percent`, `dut.screen`
  - บางข้อ (โหวต, countdown, กล่อง) จะผ่านได้หลังรวมงาน Chaiwat/Pinyapad: ให้ใส่ `` `ifdef MERGED `` หรือพิมพ์ `SKIP` ไว้ก่อน เพื่อไม่ให้ `run.py all` ของคนอื่นพัง
- บันทึก waveform: `$dumpfile("../build/x.vcd"); $dumpvars(0, tb_ชื่อ);` แล้วเปิดด้วย GTKWave/Surfer เก็บภาพใส่ `docs/images/`

### 7.2 วงจรทดสอบคีย์บอร์ดบนบอร์ด (ความเสี่ยง: USB boot keyboard กดพร้อมกันได้ไม่เกิน 6 ปุ่ม)

- `kbd_test_top`: ใช้ `arena_pixel_clock`, `reset_sync`, `keyboard_rx`, `key_decoder`, `vga_timing` (เอา `tick`) แล้วแสดง `held[11:0]` บน `LED[11:0]`, scan code ล่าสุดบน LED ที่เหลือหรือ 7-segment
- ขา LED ดูจาก master XDC: https://github.com/Digilent/digilent-xdc/blob/master/Nexys-A7-100T-Master.xdc
- `scripts/build_kbd_test.tcl`: คัดจาก `build.tcl` เปลี่ยน top และ XDC (อ่าน `rtl/*.sv` + `rtl/debug/kbd_test_top.sv`)

### 7.3 docs/test_plan.md และ docs/board_checklist.md

- test plan: ตาราง ข้อทดสอบ / วิธี (sim หรือบอร์ด) / ผลที่คาด / ผลจริง / ภาพ
- checklist บนบอร์ด: จอขึ้นภาพนิ่งไม่กระพริบ → คีย์บอร์ด → ปุ่มพร้อมกันสองคน (เดิน+กระโดด+ยิง = 6 ปุ่ม) → เมนู → 3 แผนที่ → 3 สกิล → floe → กล่อง → pause → แพ้ชนะ → rematch → SW0
- ถ้าปุ่มหาย ให้บันทึกว่าชุดไหน แล้วเสนอ lead ย้ายบางปุ่มไป Ctrl/Shift
- ระวังบอร์ดยืม: ห้ามทำกล่อง/สติกเกอร์หาย (หัก 10%) บอร์ดอยู่กับ lead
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

- `python3 sim/run.py tb_keyboard_rx`
- ตอนทดสอบบนบอร์ดต้องใช้เครื่อง Windows ที่มี Vivado (ทำร่วมกับ lead): `vivado -mode batch -source scripts/build_kbd_test.tcl` แล้ว Hardware Manager → Auto Connect → Program Device

## 10. สิ่งที่ต้องส่ง — เปิด Pull Request ภายใน **พฤหัส 10 ธ.ค. 2026**

ส่ง PR แรก (แม้ยังไม่ครบ) ภายใน **อังคาร 8 ธ.ค.** เพื่อให้เจอปัญหาตอนรวมเร็วๆ

- [ ] testbench 4 ไฟล์
- [ ] kbd_test_top + xdc + build script
- [ ] test_plan.md และ board_checklist.md
- [ ] ภาพ waveform/ผลทดสอบสำหรับ report
- [ ] `python3 sim/run.py all` ผ่านทั้งหมด
- [ ] ไม่ได้แก้ไฟล์ของคนอื่น (ดูแท็บ "Files changed" ใน PR)
- [ ] เขียนส่วนของตัวเองสำหรับ report: โมดูลทำอะไร, FSM/แผนภาพ, ปัญหาที่เจอและวิธีแก้ **พร้อมภาพ** (ใส่ใน `docs/report/<ชื่อ>.md`)

## 11. Prompt สำหรับให้ AI ช่วย (copy ทั้งก้อนไปวาง)

```text
You are helping me with my part of a university FPGA project (CPE222), a two-player
game called Penguin Panic written in SystemVerilog for the Digilent Nexys A7-100T.
I am Korn. Repository: https://github.com/MatchaGtea/penguin-panic-fpga
I work on branch korn/verification.

Before writing anything, read these files:
  README.md, docs/interfaces.md, docs/coding_rules.md, docs/tasks/04-korn.md,
  rtl/penguin_pkg.sv, rtl/arena_top.sv, and the current versions of my files.

You may ONLY create or edit these files:
- sim/tb_keyboard_rx.sv
- sim/tb_key_decoder.sv
- sim/tb_vga_timing.sv
- sim/tb_game_scenarios.sv
- rtl/debug/kbd_test_top.sv
- constr/kbd_test.xdc
- scripts/build_kbd_test.tcl
- docs/test_plan.md
- docs/board_checklist.md
- docs/images/

Rules:
- Work only on branch korn/verification. Run `git branch --show-current` before editing;
  never commit or push to main.
- Do not edit any other file. Do not change the port list of any module that
  arena_top.sv or arena_game.sv instantiates.
- SystemVerilog subset that both Icarus Verilog -g2012 and Vivado accept.
- Single 25.2 MHz clock, synchronous design, no latches, no variable division.
- Comment the code in English.
- Work in small steps. After each step run `python3 sim/run.py all` and show me
  the result. Never claim a test passed without running it.
- Explain each design decision to me, because I must answer questions about it.
Follow the specification in docs/tasks/04-korn.md section 7.
```

ถ้า AI ที่ใช้เปิด repo เองไม่ได้ ให้แนบไฟล์ตามรายการข้างบนเข้าไปในแชต

## 12. คำถามที่อาจโดนถามตอน Q&A (ตอบให้ได้ด้วยคำพูดตัวเอง)

- PS/2 หนึ่งเฟรมมีบิตอะไรบ้าง ทำไมต้อง synchronize สัญญาณภายนอก (metastability)?
- make/break code และ E0 คืออะไร?
- testbench ต่างจากวงจรจริงอย่างไร ทำไมใช้ `#delay` ได้?
- ทดสอบอะไรที่ simulation จับไม่ได้ (timing, USB keyboard จริง)?
- WNS ใน timing report คืออะไร
