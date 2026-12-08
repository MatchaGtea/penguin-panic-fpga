# ส่งต่องานให้ทีม (สถานะ 9 ธ.ค. 2026)

ไฟล์นี้สรุปทุกอย่างที่ต้องรู้เพื่อทำงานต่อจากเครื่องของตัวเอง:
- เป้าหมาย
- สถานะตอนนี้
- วิธีติดตั้งตั้งแต่ `git clone`
- สิ่งที่แก้ไปแล้ว
- วิธีเทสบนบอร์ด
- ใครต้องทำอะไรต่อ
- วิธีแก้ปัญหาที่เจอบ่อย

ต้องการรายละเอียดเพิ่ม ดูที่:
- [board_checklist.md](board_checklist.md)
- [screens.md](screens.md)
- ไฟล์งานของแต่ละคนใน [tasks/](tasks/)

---

## 0. ทำอะไรก่อน (สรุปสั้น)

1. ติดตั้งโปรแกรมตามข้อ 3 → `git clone` → สลับไป branch **`team/board-test`** → รัน `python sim/run.py all` ต้องผ่าน **10/10**
2. โหลดไฟล์ `.bit` จาก [GitHub Release](https://github.com/MatchaGtea/penguin-panic-fpga/releases/tag/board-test-2026-12-08) หรือบิลด์เอง (ข้อ 3.6)
3. หา **จอที่มีช่อง VGA** หรือ **ตัวแปลง VGA→HDMI ที่มีสายไฟ USB** (ตัวที่ไม่มีไฟเลี้ยงใช้ไม่ได้ ดูข้อ 2)
4. เทสบนบอร์ดตามลำดับในข้อ 5: `kbd_test.bit` → `arena_top.bit` (ไฟ LED) → ภาพบนจอ
5. แก้บั๊กและปรับ UI ตามข้อ 1.1 โดยจดทุกอย่างลง [team_log.md](team_log.md) จนผ่านเกณฑ์ "เสร็จ" ในข้อ 1.2

---

## 1.1 วันทำงานทีม 10 ธ.ค. (lead ไม่อยู่)

พรุ่งนี้ทีมทำงานด้วยกันโดยไม่มี lead อยู่ ต้องเทสเกมให้ครบและแก้ให้เสร็จ แล้ว lead จะมารีวิวทีหลัง

### หน้าที่

| คน | หน้าที่ |
|---|---|
| **Chaiwat** | **คนรวมงาน:** merge PR ของทุกคนเข้า `team/board-test`, บิลด์ `.bit` จาก branch นั้น, เขียนลงบอร์ด, เป็นคนหลักในการไล่ checklist และเช็คส่วนเมนู/อาวุธ/กล่องของตัวเอง |
| **Pinyapad** | เทสและแก้ HUD, เมนู, แผนที่ และค่าคลาส |
| **Akarawit** | เทสและแก้ภาพตัวละคร, แอนิเมชัน, ปืน, กระสุน และของในสนาม |
| Korn | ไม่มีงานเพิ่ม ไฟล์ของ Korn (`board_checklist.md`, `test_plan.md`, `kbd_test_top.sv`, `kbd_test.xdc`, `tb_key_decoder.sv`, `tb_game_scenarios.sv`) ให้ทีมแก้ได้เลย |
| Lead | ไม่อยู่ จะมารีวิว `team/board-test` และ [team_log.md](team_log.md) แล้ว merge เข้า `main` ทีหลัง |

### Branch และขั้นตอน

- **`team/board-test`:** branch รวมของวันนี้ แตกจาก `main` ใช้บิลด์และเทสบนบอร์ด
- **ห้าม push เข้า `main`:** lead จะเป็นคน merge `team/board-test` เข้า `main` เอง

เริ่มงาน (ทุกคน):

```powershell
git fetch origin
git checkout team/board-test
git pull
git checkout -b <ชื่อ>/fix-<เรื่อง>      # เช่น pinyapad/fix-hud-text
```

แก้เสร็จแล้ว:

```powershell
python sim/run.py all                   # ต้องผ่าน 10/10
git status                              # อย่าให้มี build/, vivado/, *.bit หลุดเข้าไป
git add <ไฟล์ที่แก้>
git commit -m "สิ่งที่แก้ สั้นๆ"
git push -u origin <ชื่อ>/fix-<เรื่อง>
```

จากนั้นเปิด Pull Request บน GitHub โดยตั้ง **base = `team/board-test`** (ไม่ใช่ `main`) แล้วบอก Chaiwat

**Chaiwat ตอนรวมงาน:**
1. merge PR บน GitHub ได้เลย (ปุ่ม Merge ใช้ได้กับ `team/board-test` แต่ห้ามใช้กับ `main`)
2. `git checkout team/board-test` → `git pull` → `python sim/run.py all`
3. บิลด์ด้วย `scripts/build.tcl` แล้วเขียนลงบอร์ด
4. จดผลลง [team_log.md](team_log.md)
5. ให้ทุกคน `git pull` branch `team/board-test` ก่อนเริ่มแก้รอบถัดไป

บิลด์แต่ละครั้งใช้เวลาประมาณ 20 นาที จึงควรรวมการแก้หลายอย่างแล้วบิลด์ทีเดียว ส่วนการแก้ภาพหรือข้อความ ให้ดูผลด้วย `python sim/run.py frame ...` ก่อน ใช้เวลาประมาณ 1–2 นาทีต่อภาพ

### กติกาการแก้ (ตกลงกับ lead แล้ว)

- **ไฟล์ของตัวเอง:** แก้ได้ทั้งหมด รวมถึงเปลี่ยน UI, ข้อความ และภาพ
- **ไฟล์ของคนอื่นในทีม:** คุยกับเจ้าของก่อน
- **ไฟล์ของ lead:** `player_physics`, `key_decoder`, `arena_top`, `projectile_system`, `combat_rules`, `penguin_pkg`, `*_art`, xdc, scripts ฯลฯ **แก้ได้** แต่ต้องทำตามนี้:
  - แก้ใน commit แยกต่างหาก
  - เขียนเหตุผลและวิธีทำให้บั๊กเกิดซ้ำไว้ใน [team_log.md](team_log.md)
  - ระวัง `penguin_pkg.sv` เป็นพิเศษ เพราะทุกโมดูลใช้ไฟล์นี้
- **ทุกการแก้ต้องจดลง [team_log.md](team_log.md):** ใครแก้, ไฟล์ไหน, ทำไม, ผลเทส ถ้าเปลี่ยน UI ให้แนบภาพก่อนและหลังด้วย
- **แก้ภาพหรือข้อความแล้ว:**
  - รัน `python sim/run.py screens` แล้ว commit ภาพใน `docs/screens/` ที่เปลี่ยนไปด้วย
  - ข้อความต้องไม่ยาวเกินกรอบ (ช่องสกิลยาวสุด 12 ตัวอักษร)
- **timing ต้องผ่านทุกครั้ง:** ตอนนี้มีระยะเผื่อแค่ประมาณ 1.8 ns
  - ถ้าบิลด์หยุดเพราะ timing ให้ดู path ที่ช้าใน `build\timing.rpt`
  - ถ้าเป็นโค้ดที่เพิ่งแก้ ให้ทำให้ง่ายลง เช่น เพิ่ม register คั่น หรือลดการเทียบที่ต่อกันยาว
  - ห้ามแก้ด้วย multicycle constraint
- **เก็บไฟล์ `.bit` ที่ใช้ได้ล่าสุดไว้เสมอ:** เช่น copy ไปเป็น `good_arena_top.bit` (ไม่เข้า git อยู่แล้ว) เผื่อตัวใหม่พัง

## 1.2 เกณฑ์ "เสร็จ" ก่อน lead มารีวิว

- [ ] `python sim/run.py all` ผ่าน 10/10 บน `team/board-test`
- [ ] บิลด์จาก `team/board-test` แล้ว timing ผ่าน (ใส่ค่า WNS ใน log)
- [ ] จอขึ้นภาพนิ่ง ไม่กระพริบ ทุกหน้าจอ
- [ ] ผ่านทุกข้อในหัวข้อ "Integrated game" ของ [board_checklist.md](board_checklist.md)
- [ ] เล่นครบทั้ง 3 แผนที่ แผนที่ละอย่างน้อย 1 แมตช์จนจบ แบบสองคนจริง
- [ ] ใช้สกิลของทั้ง 3 คลาสได้ (Agile snowball, Heavy slam, High Jumper gale flap + glide), สไลด์และ dash ใช้ได้
- [ ] กล่องอาวุธ เก็บของ ยิง กระสุนหมด, แพน้ำแข็งของ Stone Floe, pause, result, rematch, choose again, กลับหน้า title และ SW0 ใช้ได้ทั้งหมด
- [ ] เล่นแล้วไม่มีอาการปุ่มหน่วงหรือปุ่มหาย และเกมไม่ค้าง (ลองเล่นต่อเนื่องอย่างน้อย 10 นาที)
- [ ] มีรูปหรือวิดีโอจากจอจริงใน `docs/images/` (เมนู, battle HUD, สกิล, pause, result)
- [ ] [team_log.md](team_log.md) จดครบ: สิ่งที่แก้ทั้งหมด, บั๊กที่ยังค้าง, และอะไรที่อยากให้ lead ตัดสินใจ

---

## 1. เป้าหมาย

ให้เกม **Penguin Panic** รันบนบอร์ด **Nexys A7-100T** โดยมีภาพบนจอ เล่นได้สองคนด้วยคีย์บอร์ดตัวเดียว และผ่านทุกข้อใน [board_checklist.md](board_checklist.md) จากนั้น:

- ถ่ายรูปหรือวิดีโอจากบอร์ดจริง เก็บไว้ใน `docs/images/` ใช้ทำ report, slide และวิดีโอ (ยาวไม่เกิน 7 นาที)
- **11–13 ธ.ค.:** build, ลงบอร์ด, แก้บั๊กตาม checklist
- ทุกคนต้องตอบ Q&A เรื่องส่วนของตัวเองได้ ดูหัวข้อ Q&A ในไฟล์งานของแต่ละคน

---

## 2. สถานะตอนนี้

| เรื่อง | สถานะ | หมายเหตุ |
|---|---|---|
| Simulation (`python sim/run.py all`) | ✅ lint + 10/10 | |
| Timing ใน Vivado | ✅ ผ่าน | WNS ประมาณ +1.8 ถึง +3 ns แล้วแต่รอบบิลด์ เส้นที่ช้าที่สุดคือฟิสิกส์ใน `player_physics` |
| เขียน bitstream ลงบอร์ด | ✅ | DONE ติด |
| คีย์บอร์ดทุกปุ่ม รวม Shift/Ctrl ซ้าย-ขวา | ✅ | เทสด้วย kbd_test |
| กดปุ่มพร้อมกันแบบเล่นจริงสองคน | ✅ | เดิน+กระโดด+ยิง และ เดิน+สไลด์ |
| ตัวเกมเดินผ่านหน้าจอ title → battle → pause | ✅ | ดูจากไฟ LED ไม่ต้องใช้จอ |
| **ภาพบนจอจริง** | ❌ ยังไม่เคยเห็น | ตัวแปลง HDMI ที่ใช้ไม่มีไฟเลี้ยง ช่อง VGA ของบอร์ดไม่จ่ายไฟ 5V จอจึงขึ้น "No signal" |
| ทุกอย่างที่ต้องดูจากจอ | ❌ ยังไม่ได้เทส | ดูหัวข้อ "Integrated game" ใน checklist |
| ปุ่ม Pause/Break | ⏳ แก้แล้ว แต่ยังไม่ได้เทสบนบอร์ด | ตอนนี้ไม่ทำอะไร |

**สิ่งที่เจอบนบอร์ดจริง ควรรู้ไว้:**
- ชิป USB บนบอร์ดส่ง **Shift ขวาเป็นรหัส `E0 59`** ไม่ใช่ `59` แบบมาตรฐาน (แก้แล้ว รับได้ทั้ง 2 แบบ)
- ถ้ากดค้างประมาณ 10 ปุ่มพร้อมกัน คีย์บอร์ดจะปล่อยทุกปุ่ม เป็นข้อจำกัดของคีย์บอร์ดหรือ USB ไม่ใช่บั๊กของเรา และตอนเล่นจริงไม่มีใครกดเยอะขนาดนั้น
- ถ้าคีย์บอร์ดไม่ติดเลย ลองเปลี่ยนเป็นคีย์บอร์ด USB แบบมีสายธรรมดา ไม่ใช่รุ่นเกมมิ่ง ไร้สาย หรือมี hub ในตัว

---

## 3. ติดตั้งตั้งแต่ศูนย์ (Windows)

### 3.1 โปรแกรมที่ต้องมี

| โปรแกรม | ใช้ทำอะไร | วิธีลง |
|---|---|---|
| Git | ดึงและส่งโค้ด | https://git-scm.com/download/win |
| Python 3 | รัน `sim/run.py` | https://www.python.org/downloads/ (ติ๊ก **Add python.exe to PATH**) |
| Icarus Verilog | simulation | ดูข้อ 3.2 |
| Vivado ML Standard (ฟรี) | บิลด์และเขียนลงบอร์ด | ติดตั้งแล้วเลือก device **Artix-7** และติ๊ก **Install Cable Drivers** |

- โปรเจกต์นี้ทดสอบกับ **Vivado 2024.2** ถ้าในเครื่องเป็นเวอร์ชันอื่นน่าจะใช้ได้ แต่ถ้าบิลด์มี error ให้แจ้ง lead พร้อมบอกเวอร์ชัน
- ตอนบิลด์ Vivado ใช้แรมเยอะ ควรปิดโปรแกรมหนักอื่นก่อน

### 3.2 ลง Icarus Verilog

**ทาง A: ตัวติดตั้งปกติ**
- โหลดจาก https://bleyer.org/icarus/ ตอนติดตั้งติ๊ก **Add executable folder(s) to the user PATH**
- โค้ดทดสอบกับเวอร์ชัน 13.0

**ทาง B: ผ่าน MSYS2** (ใช้ทางนี้ถ้า Windows Defender บล็อกตัวติดตั้งของทาง A ซึ่งเคยเกิดกับเครื่องหนึ่งของทีมแล้ว)
1. ลง MSYS2 จาก https://www.msys2.org/
2. เปิดโปรแกรม **MSYS2 UCRT64** แล้วรัน:
   ```bash
   pacman -S mingw-w64-ucrt-x86_64-iverilog
   ```
3. ทุกครั้งที่เปิด PowerShell ใหม่ ให้รันบรรทัดนี้ก่อนใช้ `sim/run.py`:
   ```powershell
   $env:IVERILOG_DIR='C:\msys64\ucrt64\bin'; $env:PATH="$env:PATH;C:\msys64\ucrt64\bin"
   ```
   ต้องเพิ่มโฟลเดอร์นี้ไว้ **ท้าย** PATH เสมอ ถ้าใส่ไว้หน้า `python` ของ MSYS2 จะถูกเรียกแทน python ของเรา

### 3.3 Clone โปรเจกต์

ใช้โฟลเดอร์ที่ path **ไม่มีภาษาไทยและไม่มีช่องว่าง** เพราะ Icarus อ่าน path ภาษาไทยไม่ได้ เช่น `C:\work`:

```powershell
mkdir C:\work
cd C:\work
git clone https://github.com/MatchaGtea/penguin-panic-fpga.git
cd penguin-panic-fpga
git checkout team/board-test
```

ถ้าเคย clone ไว้แล้ว ให้อัปเดตให้เป็นล่าสุด:

```powershell
cd C:\work\penguin-panic-fpga
git fetch origin
git checkout team/board-test
git pull
```

### 3.4 เช็คว่า simulation ใช้ได้

```powershell
python sim/run.py all
```

ต้องเห็น `[PASS] lint` และ `10/10 testbenches passed`

ลองวาดภาพหน้าจอ 1 ภาพ (ได้ไฟล์ `build/frame.png`):

```powershell
python sim/run.py frame --frames 30 --hold D,RSHIFT
```

### 3.5 เรียก Vivado จาก PowerShell

ใช้ path เต็มของ `vivado.bat` ค่าเริ่มต้นตอนติดตั้งคือ `C:\Xilinx\Vivado\2024.2\bin\vivado.bat` ถ้าลงไว้ที่อื่นให้เปลี่ยน path ตามเครื่อง:

```powershell
$vivado = 'C:\Xilinx\Vivado\2024.2\bin\vivado.bat'
& $vivado -version
```

คำสั่ง `& $vivado ...` ในข้อต่อไปทั้งหมด ต้องรันจากโฟลเดอร์ `penguin-panic-fpga`

### 3.6 หาไฟล์ `.bit`

**ทาง A: โหลดไฟล์ที่บิลด์ไว้แล้ว (เร็วสุด)**
1. เปิด https://github.com/MatchaGtea/penguin-panic-fpga/releases/tag/board-test-2026-12-08
2. โหลด `arena_top.bit` (ตัวเกม) และ `kbd_test.bit` (เทสคีย์บอร์ด)
3. วางไว้ในโฟลเดอร์ `penguin-panic-fpga` เพื่อให้คำสั่งในข้อ 3.8 ใช้ได้เลย

ไฟล์ `*.bit` ถูก `.gitignore` ไว้แล้ว จึงไม่หลุดเข้า commit

**ทาง B: บิลด์เอง** (ต้องทำทางนี้ถ้าแก้โค้ด RTL)

```powershell
& $vivado -mode batch -source scripts/build.tcl            # ตัวเกม ประมาณ 20 นาที → build\arena_top.bit
& $vivado -mode batch -source scripts/build_kbd_test.tcl   # เทสคีย์บอร์ด ประมาณ 5 นาที → build\kbd_test\kbd_test.bit
```

- ถ้า timing ไม่ผ่าน สคริปต์จะหยุดและไม่สร้างไฟล์ `.bit` ให้อ่านสาเหตุใน `build\timing.rpt` แล้วแจ้ง lead
- ไฟล์ขยะที่ Vivado ทิ้งไว้ เช่น `clockInfo.txt`, `tight_setup_hold_pins.txt`, `*.jou`, `*.log` ลบทิ้งได้ อย่า commit

**ทาง C: เปิดใน Vivado GUI** (ใช้ตอนพรีเซ็นต์ หรืออยากดู schematic / timing)

```powershell
& $vivado -mode batch -source scripts/create_project.tcl
```

แล้วเปิดไฟล์ `vivado\penguin_panic.xpr` กด Run Synthesis → Run Implementation → Generate Bitstream

### 3.7 ต่อบอร์ด

| ต่ออะไร | ช่องบนบอร์ด |
|---|---|
| สาย micro-USB ไปคอม (ไฟเลี้ยง + เขียนโปรแกรม) | **PROG UART (J6)** |
| คีย์บอร์ด USB แบบมีสายธรรมดา | **USB HOST (J5)** |
| จอ | ช่อง **VGA** สีน้ำเงิน ใช้จอที่มีช่อง VGA หรือตัวแปลงที่เสียบไฟ USB ได้ |
| สวิตช์ SW0 | ปัดลง (ถ้าปัดขึ้นจะล้างแมตช์) |

จากนั้นเปิดสวิตช์ POWER ของบอร์ด

### 3.8 เขียนลงบอร์ด

```powershell
& $vivado -mode batch -nojournal -nolog -source scripts/program.tcl -tclargs kbd_test.bit
& $vivado -mode batch -nojournal -nolog -source scripts/program.tcl -tclargs arena_top.bit
```

- ถ้าบิลด์เอง ให้ใช้ path `build\kbd_test\kbd_test.bit` และ `build\arena_top.bit` แทน
- ต้องเห็นบรรทัด `End of startup status: HIGH` และ `Programmed ...`
- จะใช้ GUI ก็ได้: Vivado → Open Hardware Manager → Open Target → Auto Connect → Program Device
- ไฟล์ที่เขียนลงไปจะหายเมื่อปิดบอร์ด ถ้าปิดบอร์ดต้องเขียนใหม่ทุกครั้ง

**ถ้า Vivado หาบอร์ดไม่เจอ:**
1. เช็คว่าใช้ช่อง J6 และเปิดสวิตช์บอร์ดแล้ว
2. ลองเปลี่ยนสาย USB เพราะบางเส้นชาร์จไฟได้อย่างเดียว
3. ติดตั้ง cable driver: เปิดโฟลเดอร์ `C:\Xilinx\Vivado\2024.2\data\xicom\cable_drivers\nt64\` แล้วรัน `install_drivers.cmd` แบบ **Run as administrator** (หรือรัน `digilent\install_digilent.exe`) จากนั้นถอดสายบอร์ดแล้วเสียบใหม่

---

## 4. สิ่งที่แก้ไปแล้ว (8–9 ธ.ค.)

ทุกอย่างอยู่ใน `main` แล้ว ดูประวัติได้ด้วย `git log --oneline cb8f20f..main`

| commit | เรื่อง | รายละเอียด |
|---|---|---|
| `d95ff9a` | **แก้ timing** | ตอนแรก Vivado ไม่ผ่าน (WNS −28.8 ns) แก้ 4 จุด: ดูข้อ 4.1 |
| `7c7098d` | **ปุ่มยิง/สไลด์เป็น Shift/Ctrl** | คีย์บอร์ด USB ส่งปุ่มธรรมดาพร้อมกันได้แค่ 6 ปุ่ม Shift/Ctrl ไปอีกช่องทางหนึ่งจึงไม่กินโควตานี้ แก้ข้อความบนจอใน `menu_video.sv` ให้ตรง |
| `9b93f0c` | **นาฬิกา 25.2 MHz** | ภาพออกที่ 60.0 Hz ตามมาตรฐาน VGA (เดิม 25.0 MHz ได้ 59.5 Hz) |
| `45e292a` | **แกลเลอรีภาพ + สคริปต์เขียนบอร์ด** | `python sim/run.py screens`, [screens.md](screens.md), `scripts/program.tcl` |
| `4cb462f` | **แก้เอกสาร** | kbd_test เริ่มเป็นจอดำ, checklist, หัวข้อ Q&A ของ lead |
| `4eca092` | **แก้จากที่เทสบนบอร์ด** | ดูข้อ 4.2 |

### 4.1 แก้ timing (`player_physics.sv`, `projectile_system.sv`, `scripts/build.tcl`)

- **หาพื้นที่จะลง:** เดิมเช็ค 12 แท่นต่อกันเป็นสายยาว เปลี่ยนเป็นเช็คทุกแท่นพร้อมกัน แล้วเลือกแท่นที่สูงสุด ผลออกมาเหมือนเดิมทุกบิต
- **`ring_out` (ตกขอบ):** เปลี่ยนไปดูตำแหน่งปัจจุบันแทนตำแหน่งถัดไป ทำให้เกิดใหม่ช้าลง 1 เฟรม (1/60 วินาที) ซึ่งมองไม่เห็นเพราะตอนนั้นเพนกวินอยู่นอกจอ
- **รวมผลกระสุน 8 ช่อง:** เปลี่ยนจากบวกต่อกันทีละช่องเป็นรวมแบบต้นไม้ 3 ชั้น
- **`build.tcl`:** เพิ่มคำสั่ง `phys_opt_design`
- **เพิ่มเติม:** ช่วงนับถอยหลังเพนกวินจะยืนอยู่ ไม่อยู่ในท่าตก

### 4.2 แก้จากที่เทสบนบอร์ด 9 ธ.ค. (`4eca092`)

- **Shift ขวา:** บอร์ดส่งรหัส `E0 59` decoder ใน `key_decoder.sv` รับได้ทั้ง `59` และ `E0 59` แล้ว ก่อนแก้ ปุ่มยิงของ P2 ใช้ไม่ได้บนบอร์ดเลย
- **ไฟ LED ของตัวเกม** (`arena_top.sv` + `constr/nexys_a7_100t.xdc`): ใช้เช็คเกมได้โดยไม่ต้องมีจอ ดูตารางในข้อ 8
- **จอ 7-segment ใน kbd_test:** แสดงรหัสคีย์บอร์ด 4 ไบต์ล่าสุดเป็นเลขฐาน 16 ใช้หาว่าปุ่มส่งรหัสอะไรมาจริง
- **ปุ่ม Pause/Break:** ตอนนี้ไม่ทำอะไร เดิมกดแล้ว P1 สไลด์
- **`run.py frame --wait N`:** รอ N เฟรมระหว่างปุ่มที่ tap กับปุ่มที่ hold ใช้แคปท่าที่ต้องทำกลางอากาศ แกลเลอรีจึงมีภาพ slam และ glide แล้ว
- **เอกสาร:** เปลี่ยนเป็น 25.2 MHz, เพิ่มวิธีลง Icarus ผ่าน MSYS2 และจดผลจากบอร์ดลง checklist

### 4.3 ไฟล์ของเพื่อนที่ lead แก้ไป (ช่วยดูด้วย ส่วนไฟล์ของ Korn ทีมแก้ต่อได้เลย)

| เจ้าของ | ไฟล์ | แก้อะไร |
|---|---|---|
| Pinyapad | `rtl/menu_video.sv` | ข้อความปุ่มบนจอ: "PRESS SHIFT", "*+SHIFT SNOW", "*+CTRL SLIDE", "IN AIR: SLAM", "SHIFT TO READY", "A/D SELECT  SHIFT OK", "P1 A/D+SHIFT", "P2 < >+SHIFT" |
| Korn | `sim/tb_key_decoder.sv` | ใช้รหัสปุ่มใหม่ และเพิ่มเทส Shift/Ctrl 4 ปุ่ม, fake shift, Shift ขวาแบบ `E0 59` และ `59`, ปุ่ม Pause/Break |
| Korn | `sim/tb_game_scenarios.sv` | ใช้รหัสปุ่มใหม่ และเพิ่มเทสไฟ LED ตอนอยู่ใน battle |
| Korn | `rtl/debug/kbd_test_top.sv`, `constr/kbd_test.xdc` | เพิ่มจอ 7-segment แสดงรหัสคีย์บอร์ด |
| Korn | `docs/board_checklist.md` | เพิ่มสถานะ ผลจากบอร์ด และหัวข้อเทสเกมด้วยไฟ LED |

---

## 5. เทสบนบอร์ด (ทำตามลำดับ)

### 5.1 `kbd_test.bit`: จอ + คีย์บอร์ด

1. **จอ:**
   - ต้องไม่ขึ้น "No signal" ถ้าจอดำ แปลว่าสัญญาณผ่านแล้ว เพราะยังไม่มีรหัสปุ่มเข้ามา
   - กด A แล้วจอต้องเปลี่ยนเป็นสีแดง
2. **ไฟ LD0–LD11:** ติดตามปุ่มที่กดค้าง (ตารางในข้อ 8)
3. **จอ 7-segment:** แสดง 4 ไบต์ล่าสุด ไบต์ใหม่สุดอยู่ขวา ตัวอย่างที่ควรเห็น:
   - กด Ctrl ขวาค้าง: `.. .. E0 14`
   - ปล่อย Ctrl ขวา: `14 E0 F0 14`
   - กด Shift ขวาค้าง: `E0 59 E0 59`
4. **กดค้างแบบเล่นจริง:**
   - D, W, Shift ซ้าย + →, ↑, Shift ขวา → LD1, 2, 4, 7, 8, 10
   - D, S, Ctrl ซ้าย + →, ↓, Ctrl ขวา → LD1, 3, 5, 7, 9, 11
5. **Pause/Break:** 7-segment ต้องขึ้นรหัสที่ขึ้นต้นด้วย `E1` และไฟ LD0–LD11 ต้องไม่ติด (ข้อนี้ยังไม่เคยเทส)

### 5.2 `arena_top.bit`: ตัวเกม ดูจากไฟ LED (ไม่ต้องมีจอ)

LD15–LD13 คือเลขหน้าจอ: 0 title, 1 map vote, 2 เลือกตัวละคร, 3 countdown, 4 battle, 5 pause, 6 result

| ทำอะไร | ไฟที่ต้องติด | หน้าจอ |
|---|---|---|
| หลังเขียนลงบอร์ด | LD12 ติด, LD13–15 ดับ | 0 title |
| กด Shift ซ้าย | LD13 | 1 map vote |
| กด Shift ซ้ายกับ Shift ขวาพร้อมกัน | LD14 | 2 เลือกตัวละคร |
| กด Shift ทั้งคู่พร้อมกันอีกครั้ง | LD13+LD14 แล้วประมาณ 2.4 วินาทีต่อมาเหลือ LD15 | 3 → 4 battle |
| กด Esc | LD13+LD15 | 5 pause |
| กด Esc อีกครั้ง | LD15 | 4 battle |

### 5.3 ตัวเกมบนจอจริง

- ทำตามหัวข้อ **Integrated game** ใน [board_checklist.md](board_checklist.md)
- เทียบภาพบนจอกับภาพจาก simulation ใน [screens.md](screens.md) ถ้าไม่ตรง ให้ถ่ายรูปแล้วแจ้งเจ้าของส่วนนั้น
- ถ้าภาพดูผิด ให้ดูไฟ LD13–15 ประกอบด้วย จะบอกได้ว่าเกมอยู่หน้าไหนจริงๆ
- ถ่ายรูปเก็บไว้ใน `docs/images/` สำหรับ report

---

## 6. งานที่ต้องทำต่อ

### ทุกคน

1. ทำงานบน `team/board-test` ตามขั้นตอนในข้อ 1.1 ห้าม commit หรือ push เข้า `main`
   - ก่อน commit ทุกครั้งเช็คด้วย `git branch --show-current` และ `git status`
2. ถ้าแก้ไฟล์ของคนอื่นในทีม ให้คุยกับเจ้าของก่อน ส่วนไฟล์ของ lead แก้ได้ตามกติกาข้อ 1.1
3. ทุกการแก้ต้องจดลง [team_log.md](team_log.md)
4. แก้ RTL แล้วต้องผ่าน `python sim/run.py all` ก่อนเปิด PR ถ้าแก้ส่วนภาพ ให้รัน `python sim/run.py screens` แล้วดูว่าภาพยังถูกต้อง
5. เตรียมตอบ Q&A ส่วนของตัวเองตามไฟล์งาน และเข้าใจภาพรวมของทั้งระบบด้วย

### Chaiwat: คนรวมงานและเทสบนบอร์ด (รับงานเทสบอร์ดต่อจาก Korn)

- รวม PR เข้า `team/board-test`, บิลด์, เขียนลงบอร์ด และจดลง [team_log.md](team_log.md) ข้อ 3
- ไล่ [board_checklist.md](board_checklist.md) ให้ครบบนจอจริง: ติ๊กแต่ละข้อ แล้วจดวันที่, คีย์บอร์ดรุ่นที่ใช้ และปัญหาที่เจอไว้ใน "Session record"
- เทสปุ่ม Pause/Break (ข้อ 5.1)
- ใส่ผลจากบอร์ดลง [test_plan.md](test_plan.md)

### Pinyapad (HUD, เมนู)

- เช็คข้อความใหม่ใน `menu_video.sv` (ข้อ 4.3) บนจอจริง ถ้าอยากเปลี่ยนคำ เปลี่ยนได้เลย แต่ต้องไม่ยาวเกินกรอบ (ช่องสกิลยาวสุด 12 ตัวอักษร)
- ภาพใน `docs/report/img/` ยังเป็นปุ่มเก่า (เช่น "PRESS C OR [") ให้แคปใหม่ด้วย `python sim/run.py frame ...` หรือใช้ภาพใน `docs/screens/`
- เช็ค HUD และหน้าเมนูทุกหน้าบนจอจริงเทียบกับ [screens.md](screens.md)

### Chaiwat: ส่วนของตัวเอง (เมนู, อาวุธ, กล่อง)

- เช็คบนจอจริงตามหัวข้อ Integrated game:
  - ไหลของเมนู
  - ในหน้าโหวตแผนที่และหน้าเลือกตัวละคร: Shift = พร้อม, Ctrl = ยกเลิกพร้อม
  - กล่องอาวุธ เก็บของ ยิง กระสุนหมด
  - pause, result, rematch, choose again
- ถ้าใน report มีคำอธิบายปุ่มเก่า (C, V, `[`, `]`) ให้เปลี่ยนเป็น Shift/Ctrl

### Akarawit (ภาพตัวละคร, ปืน, ของในสนาม)

- เช็คตัวละคร แอนิเมชัน ปืน กระสุน และกล่องบนจอจริง เทียบกับภาพ 05–16 ใน [screens.md](screens.md) โดยเฉพาะภาพใหม่ 15 (glide) และ 16 (slam)
- ถ้าสีบนจอจริงต่างจากภาพ sim มาก ให้ถ่ายรูปเก็บไว้ จอ VGA แต่ละรุ่นให้สีไม่เท่ากัน

### Lead (Pannatorn): หลังวันทำงานทีม

- รีวิว `team/board-test` และ [team_log.md](team_log.md) โดยดูการแก้ในไฟล์ของ lead (⚠️) เป็นพิเศษ แล้ว merge เข้า `main` ในเครื่องตามขั้นตอนของทีม
- อัปโหลดไฟล์ `.bit` ตัวใหม่ขึ้น release
- ทำ report, slide และวิดีโอ (≤ 7 นาที)
- Q&A ตามหัวข้อใน [tasks/00-lead.md](tasks/00-lead.md) ซึ่งตอนนี้มีเรื่อง timing, Shift/Ctrl และ 25.2 MHz แล้ว

---

## 7. แก้ปัญหาที่เจอบ่อย

| อาการ | ลองทำ |
|---|---|
| จอขึ้น "No signal" | 1) ตั้ง input ของจอเป็น VGA 2) ถ้าใช้ตัวแปลง HDMI ต้องเสียบไฟ USB ของตัวแปลง 3) ลองด้วย kbd_test ก่อน 4) ดูว่า LD12 ติดไหม (บอกว่าวงจรทำงาน) |
| จอดำแต่ไม่ขึ้น No signal (kbd_test) | ปกติ สัญญาณผ่านแล้ว ลองกด A |
| ไฟ LED ไม่ติดเมื่อกดปุ่ม | ดูว่าเสียบคีย์บอร์ดที่ J5 ถอดเสียบใหม่ ลองคีย์บอร์ดธรรมดาตัวอื่น ใช้จอ 7-segment ของ kbd_test ดูว่ามีรหัสเข้ามาไหม |
| ปุ่มหนึ่งใช้ไม่ได้ | อ่านรหัสจริงจากจอ 7-segment แล้วเทียบกับตาราง case ใน `rtl/key_decoder.sv` แบบที่เจอกับ Shift ขวา |
| Vivado หาบอร์ดไม่เจอ | ใช้ช่อง J6, เปิดสวิตช์, เปลี่ยนสาย, ลง cable driver (ข้อ 3.8) |
| บิลด์หยุดเพราะ timing ไม่ผ่าน | ดู `build\timing.rpt` ตรงหัวข้อ Max Delay Paths ว่า path ไหนช้า แล้วแจ้ง lead ห้ามแก้ด้วย multicycle constraint |
| `iverilog not found` หรือ error ตอนเรียก iverilog | ตั้ง `IVERILOG_DIR` และ PATH ตามข้อ 3.2 |
| compile ไม่ผ่านเพราะ path แปลก | ย้ายโปรเจกต์ไปโฟลเดอร์ที่ไม่มีภาษาไทยและไม่มีช่องว่าง |
| เครื่องค้างตอนรัน xsim | อย่ารัน `tb_arena_video` ด้วย Vivado xsim เพราะใช้แรมมากกว่า 50 GB ให้ใช้ Icarus (`sim/run.py`) แทน |
| `git status` มีไฟล์แปลกๆ | `build/`, `vivado/`, `*.bit` ถูก ignore อยู่แล้ว ส่วน `clockInfo.txt`, `*.jou`, `*.log` ลบทิ้งได้ |

---

## 8. ข้อมูลอ้างอิง

### ปุ่ม

| การกระทำ | P1 | P2 |
|---|---|---|
| เดิน / กระโดด / ลงแท่น | A D / W / S | ← → / ↑ / ↓ |
| ยิง (และยืนยันในเมนู) | Shift ซ้าย | Shift ขวา |
| dash (และยกเลิก "พร้อม" ในหน้าโหวตแผนที่/เลือกตัวละคร) | Ctrl ซ้าย | Ctrl ขวา |
| สไลด์ (บนพื้น) / slam ของ Heavy (กลางอากาศ) | S + Ctrl ซ้าย | ↓ + Ctrl ขวา |
| snowball (Agile) | S + Shift ซ้าย | ↓ + Shift ขวา |
| gale flap + glide (High Jumper) | กด W อีกครั้งกลางอากาศ แล้วกดค้าง | กด ↑ อีกครั้งกลางอากาศ แล้วกดค้าง |
| หยุดเกม | Esc หรือ P | |

### รหัสที่อ่านได้จากบอร์ดจริง (จอ 7-segment ของ kbd_test)

| ปุ่ม | ตอนกด | ตอนปล่อย |
|---|---|---|
| Shift ซ้าย | `12` (ถ้ากดค้างจะส่งซ้ำ) | `F0 12` |
| Ctrl ซ้าย | `14` | `F0 14` |
| Shift ขวา | **`E0 59`** | `E0 F0 59` |
| Ctrl ขวา | `E0 14` | `E0 F0 14` |
| ลูกศร ← → ↑ ↓ (รหัสมาตรฐาน ยังไม่ได้อ่านจาก 7-segment แต่ไฟ LED ติดถูก) | `E0 6B` / `E0 74` / `E0 75` / `E0 72` | `E0 F0 ..` |

### ไฟ LED

| LED | `kbd_test.bit` | `arena_top.bit` |
|---|---|---|
| LD0–LD5 | P1: A D W S Shift ซ้าย Ctrl ซ้าย | เหมือนกัน |
| LD6–LD11 | P2: ← → ↑ ↓ Shift ขวา Ctrl ขวา | เหมือนกัน |
| LD12–LD15 | เลขหลักท้ายของรหัสล่าสุด | LD12 = วงจรทำงาน, LD13–15 = เลขหน้าจอ |
| 7-segment | รหัส 4 ไบต์ล่าสุด | ไม่ใช้ |

### คำสั่งที่ใช้บ่อย

```powershell
python sim/run.py all                       # lint + testbench ทั้งหมด
python sim/run.py tb_game                   # รัน testbench ตัวเดียว
python sim/run.py frame --map 1 --hold D,LSHIFT --out build/x.png   # วาด 1 ภาพ
python sim/run.py screens                   # วาดแกลเลอรีใหม่ทั้งชุด (ประมาณ 30 นาที)
& $vivado -mode batch -source scripts/build.tcl
& $vivado -mode batch -source scripts/build_kbd_test.tcl
& $vivado -mode batch -nojournal -nolog -source scripts/program.tcl -tclargs build\arena_top.bit
& $vivado -mode batch -source scripts/create_project.tcl
```

ชื่อปุ่มที่ใช้กับ `--hold` และ `--tap`: `A D W S LSHIFT LCTRL LEFT RIGHT UP DOWN RSHIFT RCTRL ESC P`

### ไฟล์สำคัญ

| ไฟล์ | คืออะไร |
|---|---|
| `rtl/arena_top.sv` | top ของเกม ต่อทุกโมดูลเข้าด้วยกัน และขับไฟ LED |
| `rtl/key_decoder.sv` | แปลงรหัสคีย์บอร์ดเป็นปุ่มของเกม |
| `rtl/debug/kbd_test_top.sv` | top ของ kbd_test |
| `constr/nexys_a7_100t.xdc`, `constr/kbd_test.xdc` | กำหนดขาของบอร์ด |
| `scripts/build.tcl`, `scripts/build_kbd_test.tcl` | สคริปต์บิลด์ |
| `scripts/program.tcl` | สคริปต์เขียนลงบอร์ด |
| `scripts/create_project.tcl` | สร้างโปรเจกต์ไว้เปิดใน Vivado GUI |
| `sim/run.py` | รัน simulation และวาดภาพ |
| [board_checklist.md](board_checklist.md) | สิ่งที่ต้องเทสบนบอร์ด และผลที่ได้ |
| [screens.md](screens.md) | ภาพที่จอควรแสดง |
| [interfaces.md](interfaces.md) | สัญญาณระหว่างโมดูล |
