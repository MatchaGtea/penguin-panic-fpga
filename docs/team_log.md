# บันทึกงานทีม (team/board-test)

lead จะอ่านไฟล์นี้ตอนรีวิวก่อน merge `team/board-test` เข้า `main` ช่วยจดให้ครบและสั้น เพิ่มแถวใหม่ไว้ล่างสุดของแต่ละตาราง

วิธีใช้: [team_handoff.md](team_handoff.md) ข้อ 1.1

## 1. การแก้ทุกครั้ง

ใส่ทุก commit ที่แก้ใน `team/board-test` ถ้าเป็นไฟล์ของ lead ให้ใส่ ⚠️ ไว้หน้าชื่อไฟล์ และเขียนวิธีทำให้บั๊กเกิดซ้ำในช่อง "ทำไม"

| วันเวลา | ใคร | ไฟล์ | แก้อะไร | ทำไม / วิธีทำให้บั๊กเกิดซ้ำ | เทสยังไง | PR / commit |
|---|---|---|---|---|---|---|
| 9 ธ.ค. | Pannatorn (lead) | `rtl/menu_video.sv` (Pinyapad) | หน้าเลือกตัวละคร: คำแนะนำด้านล่างจาก 2 บรรทัดเป็น 1 แถวแบ่งฝั่ง "P1 A/D+SHIFT" / "P2 < >+SHIFT" แบบหน้าโหวตแผนที่ | บรรทัด "SHIFT TO READY" ชิดขอบล่างจอ (y 231–238 จาก 240) และอัดติดบรรทัดบน ดู `--screen 2` | `sim/run.py frame --screen 2`, sim all 10/10 | |
| 9 ธ.ค. | Pannatorn (lead) | `rtl/menu_video.sv` (Pinyapad) | Countdown: "GET READY!" เป็นสี CYAN ตาม design และมีกรอบพื้นเข้มรอง | ตัวหนังสือขาวเล็กทับพื้นแผนที่สีอ่อนตรงๆ อ่านไม่ออก ดู `--screen 3` | `sim/run.py frame --screen 3`, sim all 10/10 | |
| 9 ธ.ค. | Pannatorn (lead) | `rtl/hud_video.sv` (Pinyapad) | Battle HUD: กล่อง dash กว้าง 22 → 32 px (เท่าป้าย DASH), ป้ายขยับไปอยู่เหนือกล่องพอดี, ลูกศรอยู่กลางกล่อง | ป้าย DASH (กว้าง 32) เริ่มที่ x=61 ทับมุมขวาบนของกรอบอาวุธ และกว้างกว่ากล่อง dash (22) ดูภาพ battle ใดก็ได้ | `sim/run.py frame --map 0 --classes 0,1 --frames 60`, sim all 10/10 | |
| 9 ธ.ค. | Pannatorn (lead) | ⚠️ `sim/frame_dump.sv`, ⚠️ `sim/run.py` | เพิ่ม `--winner 1/2` บังคับให้แมตช์จบ ใช้กับภาพ result ในแกลเลอรี | ภาพ 18-result เดิมบังคับหน้า result ตอนยังไม่มีผู้ชนะ จึงขึ้น "GAME OVER" และแท่นว่าง ดูเหมือนบั๊ก แต่เกมจริงวาดเพนกวินผู้ชนะบนแท่นได้ปกติ (เช็คด้วย `--screen 6 --classes 0,1 --winner 1`) | ภาพ 18-result ใหม่ | |
| 10 ธ.ค. | Pannatorn (lead) | `rtl/match_events.sv` (ใหม่) | Sudden Death, ตัวสุ่ม event (ตอนนี้มีแค่ Low Gravity 8 วินาที ทุก 15–23 วินาที เริ่มที่ 20 วินาที), hitstop (โดนแรง 3 เฟรม, ตกขอบ 5 เฟรม), จอสั่น, ป้ายประกาศ, สัญญาณเสียง | ฟีเจอร์จากเกมเบราว์เซอร์ที่ยังไม่มี (กลุ่ม A) ตัดสินใจทุกอย่างเฟรมละครั้งจากค่าใน register จึงไม่อยู่บนเส้นทางฟิสิกส์ | sim all 10/10, `tb_game` เพิ่มเทส hitstop และ sudden death | |
| 10 ธ.ค. | Pannatorn (lead) | ⚠️ `rtl/arena_game.sv` | ต่อ `match_events`, `running` = live && !freeze (hitstop หยุดทุกบล็อก), แรงโน้มถ่วงครึ่งหนึ่งตอน Low Gravity, พอร์ตใหม่ `sudden low_gravity shake banner sound_events` | เหมือนข้างบน | sim all 10/10 | |
| 10 ธ.ค. | Pannatorn (lead) | ⚠️ `rtl/player_physics.sv` | พอร์ตใหม่ `sudden`: ถ้าทั้งคู่เหลือ 1 ชีวิต ดัน percent ขึ้นเป็นอย่างน้อย 100 (แตะแค่ register percent ไม่ใช่สมการการเคลื่อนที่) | Sudden Death | `tb_game` "sudden death: both … 100%" | |
| 10 ธ.ค. | Pannatorn (lead) | ⚠️ `rtl/penguin_pkg.sv` | เพิ่ม `PAUSE_*` และ `BAN_*` (ไม่แก้ค่าเดิม) | เมนู pause และป้ายประกาศ | sim all 10/10 | |
| 10 ธ.ค. | Pannatorn (lead) | `rtl/weapon_system.sv` (Chaiwat) | พอร์ตใหม่ `crate_rush`: ตอน sudden death ตัวนับกล่องนับทีละ 2 | Sudden Death "crates x2" | `tb_weapon_system` (ต่อ `crate_rush=0`) | |
| 10 ธ.ค. | Pannatorn (lead) | `rtl/screen_fsm.sv` (Chaiwat) | หน้า pause: W/S หรือ ↑/↓ เลือก, Shift ยืนยัน Resume / Restart / Map select / Title, Esc ยัง resume ได้ ใช้พอร์ต `result_cursor` ร่วม | เกมเดิมมีเมนู pause, ของเรามีแค่ Resume | `tb_screen_fsm` เพิ่มเทสเมนู pause | |
| 10 ธ.ค. | Pannatorn (lead) | `rtl/menu_video.sv` (Pinyapad) | ป้าย "P1/P2 RING-OUT!" (แถบเต็มจอ ตัวใหญ่ กะพริบขาว/สีทีม หลังลองบนบอร์ดแล้วแบบกรอบเล็กไม่เท่), "! SUDDEN DEATH !", "! LOW GRAVITY !" ระหว่าง battle, หน้า pause 4 ปุ่ม | เหมือนข้างบน | ภาพ 17, 19, 20 | |
| 10 ธ.ค. | Pannatorn (lead) | ⚠️ `rtl/arena_top.sv`, ⚠️ `constr/nexys_a7_100t.xdc`, `rtl/sound_fx.sv` (ใหม่), `rtl/snow_overlay.sv` (ใหม่) | SW1 = ปิดเสียง, ขา AUD_PWM (A11) / AUD_SD (D12), เสียงเอฟเฟกต์ 1 เสียงแบบ square/noise, กล้องสั่นผ่าน register ก่อนเข้า `arena_video`, หิมะตก (ไม่ตกใน Ice Cavern) | เสียง/ความรู้สึกตอนเล่น | เสียง: sim แยกเช็คว่ามีสัญญาณตอน ring-out และเงียบตอนปิด SW1 (ยังไม่ได้ฟังบนบอร์ด) | |
| 10 ธ.ค. | Pannatorn (lead) | ⚠️ `sim/tb_game.sv`, `sim/tb_screen_fsm.sv`, `sim/tb_weapon_system.sv`, `sim/tb_game_scenarios.sv`, ⚠️ `sim/frame_dump.sv`, ⚠️ `sim/run.py` | `SW` กว้าง 2 บิต, เทสใหม่, `--banner N` | `tb_game` เดิมคาดว่าเฟรมถัดจาก ring-out เกมยังเดิน ตอนนี้มี hitstop จึงต้องรอ 6 เฟรม | sim all 10/10 | |

## 2. การเปลี่ยน UI (เมนู, HUD, ภาพ, ข้อความ)

| ใคร | หน้าจอ | ก่อน → หลัง | ภาพ (path ใน `docs/screens/` หรือ `docs/images/`) |
|---|---|---|---|
| Pannatorn (lead) | เลือกตัวละคร | "A/D OR < > TO SELECT" + "SHIFT TO READY" 2 บรรทัดชิดขอบล่าง → "P1 A/D+SHIFT" ซ้าย / "P2 < >+SHIFT" ขวา บรรทัดเดียว | `docs/screens/03-char-select.png` (ก่อน: commit `d1f180a`) |
| Pannatorn (lead) | Countdown | "GET READY!" ขาวทับแผนที่ → CYAN บนกรอบเข้ม | `docs/screens/04-countdown.png` |
| Pannatorn (lead) | Battle HUD | ป้าย DASH ทับกรอบอาวุธ, กล่องแคบกว่าป้าย → กล่องกว้างเท่าป้าย ไม่ทับกัน | `docs/screens/05`–`16`, `17-pause.png` |
| Pannatorn (lead) | Result (ภาพแกลเลอรีเท่านั้น) | GAME OVER + แท่นว่าง → P1 WINS! + เพนกวินบนแท่น | `docs/screens/18-result.png` |
| Pannatorn (lead) | Pause | ปุ่ม RESUME ปุ่มเดียว → RESUME / RESTART / MAP SELECT / TITLE + "W/S PICK  SHIFT OK" | `docs/screens/17-pause.png` |
| Pannatorn (lead) | Battle | ไม่มี → ป้ายประกาศกลางบน และหิมะตก (Shipwreck, Stone Floe) | `docs/screens/19-sudden-death.png`, `20-low-gravity.png`, ภาพ battle ทุกภาพ |

## 3. บิลด์และเขียนลงบอร์ด

| วันเวลา | commit ของ `team/board-test` | timing ผ่านไหม (WNS) | ผลบนบอร์ด | ไฟล์ `.bit` ที่ใช้ได้ล่าสุดเก็บไว้ที่ |
|---|---|---|---|---|
| 9 ธ.ค. | release `board-test-2026-12-08` (ไม่ได้บิลด์เอง) | ตาม release | **ภาพขึ้นบนจอจริงเป็นครั้งแรก** title → map vote → เลือกตัวละคร → countdown → battle → pause ภาพตรงกับ sim ทุกหน้า (lead ดูด้วยตา) หมายเหตุ: ถ้าบอร์ดรีเซ็ต/ปิดเปิด จะขึ้น demo ของ Digilent จาก flash ต้องเขียน bit ใหม่ | release `board-test-2026-12-08` |
| 10 ธ.ค. 00:09 | `d1f180a` + UI fix (ยังไม่ commit) | ✅ WNS +2.043 ns, WHS +0.024 ns; BRAM 94/135, LUT 37,707/63,400 (59%) | เขียนลงบอร์ดแล้ว รอดูบนจอ | `ui_fix_arena_top.bit` (เครื่อง lead) |
| 10 ธ.ค. 00:35 | UI fix + กลุ่ม A (ยังไม่ commit) | ✅ WNS +2.403 ns, WHS +0.091 ns; BRAM 94/135, LUT 38,003/63,400 (60%) | บนจอผ่านทุกอย่าง ยกเว้นป้าย ring-out (แก้ในรอบถัดไป) เสียงยังไม่ได้ฟัง | — |
| 10 ธ.ค. 01:17 | กลุ่ม A + ป้าย ring-out ใหม่ (ยังไม่ commit) | ✅ WNS +2.849 ns, WHS +0.040 ns; BRAM 94/135, LUT 38,024/63,400 (60%) | เขียนลงบอร์ดแล้ว รอดูป้าย ring-out และฟังเสียง | `groupA_arena_top.bit` (เครื่อง lead) |

## 4. ผลเทสตามเกณฑ์ "เสร็จ" ([team_handoff.md](team_handoff.md) ข้อ 1.2)

| เกณฑ์ | ผ่านไหม | หมายเหตุ |
|---|---|---|
| sim 10/10 บน `team/board-test` | | |
| timing ผ่าน | | |
| จอนิ่ง ไม่กระพริบ ทุกหน้าจอ | | |
| Integrated game ใน checklist ครบ | | |
| เล่นครบ 3 แผนที่ (Shipwreck / Stone Floe / Ice Cavern) | | |
| สกิลครบ 3 คลาส + สไลด์ + dash | | |
| กล่อง/อาวุธ/แพน้ำแข็ง/pause/result/rematch/choose again/title/SW0 | | |
| เล่นต่อเนื่อง 10 นาที ปุ่มไม่หน่วง ไม่หาย เกมไม่ค้าง | | |
| รูปและวิดีโอใน `docs/images/` | | |

ข้อมูลอุปกรณ์ที่ใช้เทส:
- จอ / ตัวแปลง:
- คีย์บอร์ด (ยี่ห้อ/รุ่น):
- Vivado version: 2024.2

## 5. บั๊กที่ยังค้าง

| อาการ | วิธีทำให้เกิดซ้ำ | ไฟล์ที่น่าจะเกี่ยว | ใครดูอยู่ |
|---|---|---|---|
| | | | |

## 6. เรื่องที่อยากให้ lead ตัดสินใจ

- ไอคอนตัวละครในหน้าเลือกตัวละครที่ยังไม่มีใครเลือก ใช้สีทีม P1 (ฟ้า) ทำให้ Heavy เป็นเสื้อฟ้า ไม่ใช่เสื้อแดงแบบภาพ design (ใน design ตัวแดงเพราะเป็น CPU/P2) ตอนนี้ปล่อยไว้ตามเดิมเพราะตรงกับ HUD และตัวในสนาม ถ้าอยากให้ช่องว่างใช้สีกลางต้องเพิ่มภาพชุดที่สามใน `hud.mem`
