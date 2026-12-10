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
| 10 ธ.ค. | Pannatorn (lead) | `rtl/screen_fsm.sv` (Chaiwat) | หน้า Title เป็นเมนู 2 ข้อ PLAY / HOW TO PLAY (W/S หรือ ↑/↓ เลือก, Shift ยืนยัน) ข้อ PLAY ทำเหมือนเดิม; หน้าใหม่ `SCR_HOW_TO` (ค่า 7): A/D หรือ ←/→ สลับ 2 หน้า, Shift หรือ Esc/P กลับ Title ใช้พอร์ต `result_cursor` ร่วม (Title: 0=PLAY 1=HOW TO PLAY, HOW TO: บิต 0 = หน้า) ไม่เพิ่มพอร์ต, เคอร์เซอร์ Title รีเซ็ตเป็น PLAY ทุกครั้งที่กลับมา Title (reset / pause / result / how to) | ผู้เล่นใหม่ไม่รู้ปุ่มและสกิล, สกิล/ปืน/surprise เพิ่มเยอะแล้ว | `tb_screen_fsm` เพิ่มเทสเมนู Title, สลับหน้า, กลับ Title, SW0 (`clear_match`) ตอนอยู่ How to Play ยังไป map vote เหมือนเดิม | |
| 10 ธ.ค. | Pannatorn (lead) | `rtl/menu_video.sv` (Pinyapad) | Title: ปุ่ม PLAY / HOW TO PLAY สไตล์เดียวกับปุ่ม pause (เลือก = ขาว/CYAN, ไม่เลือก = EDGE/INSET) + แถบคำแนะนำ "W/S PICK  SHIFT OK" แทน "PRESS SHIFT" (เอา `title_frames` ที่ใช้กะพริบออก); หน้า How to Play 2 หน้า (CONTROLS & SKILLS / GUNS & SURPRISES) พื้นเข้มเต็มจอ ข้อความ ≤ 20 ตัว วางบนกริด ไม่เพิ่ม ROM ใหม่ | เหมือนข้างบน | ภาพ 01, 21, 22 (`--screen 0`, `--screen 7`, `--screen 7 --page 2`) | |
| 10 ธ.ค. | Pannatorn (lead) | ⚠️ `rtl/match_events.sv`, ⚠️ `rtl/penguin_pkg.sv`, `rtl/crack_ice.sv` (ใหม่), `rtl/orca_event.sv` (ใหม่), `rtl/orca_art.sv` (ใหม่), `mem/orca*.mem`, `art/source/vfx/orca.png`, ⚠️ `tools/art_convert.py` | Polar surprise ครบ 5 แบบตามเกมเบราว์เซอร์: เริ่ม 10.5 วิ แล้วทุก 12–16 วิ ไม่ซ้ำตัวล่าสุด (บวกตัวนับ `spin` เข้าไปตอนสุ่ม เพราะ LFSR ถูกอ่านทุก 420,000 clock เท่ากัน บิตจึงวนซ้ำ ใน sim 6000 เฟรมเดิมได้แค่ 3 แบบ ตอนนี้ได้ครบ 5); Blizzard 7 วิ, Golden Fish, Cracking Ice (สั่น 1.6 วิ แตก 4.5 วิ), Orca Ambush (เตือน 1.05 วิ แล้วกระโดดข้ามช่องกลาง โดน +25 %); `banner` 4 บิต, `EV_*`, `SCR_HOW_TO` | ให้เหมือนเกมต้นฉบับ (Proposal หน้า 1 พูดถึง surprise 5 แบบ) | `tb_game` เพิ่มเทส blizzard, cracking ice, orca | |
| 10 ธ.ค. | Pannatorn (lead) | ⚠️ `rtl/arena_game.sv`, ⚠️ `rtl/player_physics.sv`, ⚠️ `rtl/arena_top.sv`, `rtl/snow_overlay.sv`, `rtl/sound_fx.sv` | ต่อ surprise ทั้งหมด; แรงที่ส่งเข้าฟิสิกส์ผ่าน register 1 ชั้น (× 1.375 ถ้าคู่แข่ง overcharge, หรือแรงจากวาฬ); platform แตก = `plat_valid & ~broken` ผ่าน register; Blizzard เลื่อนตำแหน่งคงที่ (ไม่มีคูณ); หิมะเอียงตามลม; เสียงเมนูในหน้า How to Play | เหมือนข้างบน, ไม่ให้เส้นทาง timing ของฟิสิกส์ยาวขึ้น | sim all 10/10 | |
| 10 ธ.ค. | Pannatorn (lead) | `rtl/weapon_system.sv` (Chaiwat) | `golden_crate` ปล่อยกล่องทองทันที, เก็บแล้ว overcharge 8 วิ (ยิงถี่ 2 เท่า), พอร์ต `crate_golden`, `overcharge` | Golden Fish | `tb_weapon_system` เพิ่มเทสกล่องทองและ overcharge | |
| 10 ธ.ค. | Pannatorn (lead) | `rtl/arena_video.sv` (Akarawit), `rtl/menu_video.sv` (Pinyapad) | วาดวาฬ ครีบเตือน ฟองน้ำ, รอยร้าว/น้ำแข็งแตกทับ platform, กล่องทอง, กระสุนทองตอน overcharge; ป้าย ORCA / BLIZZARD / GOLDEN FISH / CRACKING ICE | เหมือนข้างบน | ภาพใน sim (วาฬ, ครีบ, แตก, กล่องทอง) ยังไม่ได้ดูบนบอร์ด | |
| 10 ธ.ค. | Pannatorn (lead) | ⚠️ `scripts/program_flash.tcl` (ใหม่), `docs/interfaces.md`, `docs/tasks/00-lead.md`, `docs/plan_remaining.md`, `.gitignore` | เขียนเกมลง flash ให้บอร์ดเปิดแล้วเข้าเกมเอง, เอกสารโมดูลใหม่, Q&A, แผนงาน, ไม่เก็บ `clockInfo.txt` | วันเดโมไม่ต้องพึ่งคอม | flash ยังไม่ได้ลองบนบอร์ด | |
| 10 ธ.ค. | Pannatorn (lead) | ⚠️ `sim/frame_dump.sv`, ⚠️ `sim/run.py`, `docs/screens.md`, `docs/screens/23–29` | แกลเลอรีเพิ่มภาพ surprise และป้ายตกขอบ 7 ภาพ, ตัวเลือก `--event N --evwait N` สำหรับเรนเดอร์ surprise จริง; เรนเดอร์ใหม่ทั้ง 29 ภาพ (ภาพ 01–22 ได้เหมือนเดิมทุก byte) | แกลเลอรีบน GitHub ยังไม่มีหน้าของ surprise | ดูภาพใหม่ทั้ง 7 ภาพด้วยตา | |
| 10 ธ.ค. | Pannatorn (lead) | ⚠️ `sim/tb_screen_fsm.sv`, `sim/tb_game_scenarios.sv`, ⚠️ `sim/frame_dump.sv`, ⚠️ `sim/run.py`, `docs/screens.md` | เทส Title เมนู / How to Play (ผ่าน keyboard path จริงใน `tb_game_scenarios`: S → Shift → D → Esc); `--page N` และ `--cursor N` บังคับเคอร์เซอร์ (frame_dump `+CURSOR=`); รายการแกลเลอรี 21, 22 | `--screen 7` บังคับหน้าได้แต่หน้า 2 ต้องบังคับเคอร์เซอร์ด้วย | sim all 10/10 | |

## 2. การเปลี่ยน UI (เมนู, HUD, ภาพ, ข้อความ)

| ใคร | หน้าจอ | ก่อน → หลัง | ภาพ (path ใน `docs/screens/` หรือ `docs/images/`) |
|---|---|---|---|
| Pannatorn (lead) | เลือกตัวละคร | "A/D OR < > TO SELECT" + "SHIFT TO READY" 2 บรรทัดชิดขอบล่าง → "P1 A/D+SHIFT" ซ้าย / "P2 < >+SHIFT" ขวา บรรทัดเดียว | `docs/screens/03-char-select.png` (ก่อน: commit `d1f180a`) |
| Pannatorn (lead) | Countdown | "GET READY!" ขาวทับแผนที่ → CYAN บนกรอบเข้ม | `docs/screens/04-countdown.png` |
| Pannatorn (lead) | Battle HUD | ป้าย DASH ทับกรอบอาวุธ, กล่องแคบกว่าป้าย → กล่องกว้างเท่าป้าย ไม่ทับกัน | `docs/screens/05`–`16`, `17-pause.png` |
| Pannatorn (lead) | Result (ภาพแกลเลอรีเท่านั้น) | GAME OVER + แท่นว่าง → P1 WINS! + เพนกวินบนแท่น | `docs/screens/18-result.png` |
| Pannatorn (lead) | Pause | ปุ่ม RESUME ปุ่มเดียว → RESUME / RESTART / MAP SELECT / TITLE + "W/S PICK  SHIFT OK" | `docs/screens/17-pause.png` |
| Pannatorn (lead) | Battle | ไม่มี → ป้ายประกาศกลางบน และหิมะตก (Shipwreck, Stone Floe) | `docs/screens/19-sudden-death.png`, `20-low-gravity.png`, ภาพ battle ทุกภาพ |
| Pannatorn (lead) | Title | ปุ่ม "PRESS SHIFT" ปุ่มเดียว (กะพริบ) → ปุ่ม PLAY / HOW TO PLAY เลือกด้วย W/S หรือ ↑/↓ + "W/S PICK  SHIFT OK" | `docs/screens/01-title.png` (ก่อน: commit `c66f99d`) |
| Pannatorn (lead) | How to Play (ใหม่) | ไม่มี → 2 หน้า: ปุ่มของ P1/P2 + สกิลตัวละคร, ปืนจากกล่อง + surprise + Sudden Death; A/D สลับหน้า, Shift/Esc กลับ | `docs/screens/21-how-to-play-1.png`, `22-how-to-play-2.png` |

## 3. บิลด์และเขียนลงบอร์ด

| วันเวลา | commit ของ `team/board-test` | timing ผ่านไหม (WNS) | ผลบนบอร์ด | ไฟล์ `.bit` ที่ใช้ได้ล่าสุดเก็บไว้ที่ |
|---|---|---|---|---|
| 9 ธ.ค. | release `board-test-2026-12-08` (ไม่ได้บิลด์เอง) | ตาม release | **ภาพขึ้นบนจอจริงเป็นครั้งแรก** title → map vote → เลือกตัวละคร → countdown → battle → pause ภาพตรงกับ sim ทุกหน้า (lead ดูด้วยตา) หมายเหตุ: ถ้าบอร์ดรีเซ็ต/ปิดเปิด จะขึ้น demo ของ Digilent จาก flash ต้องเขียน bit ใหม่ | release `board-test-2026-12-08` |
| 10 ธ.ค. 00:09 | `d1f180a` + UI fix (ยังไม่ commit) | ✅ WNS +2.043 ns, WHS +0.024 ns; BRAM 94/135, LUT 37,707/63,400 (59%) | เขียนลงบอร์ดแล้ว รอดูบนจอ | `ui_fix_arena_top.bit` (เครื่อง lead) |
| 10 ธ.ค. 00:35 | UI fix + กลุ่ม A (ยังไม่ commit) | ✅ WNS +2.403 ns, WHS +0.091 ns; BRAM 94/135, LUT 38,003/63,400 (60%) | บนจอผ่านทุกอย่าง ยกเว้นป้าย ring-out (แก้ในรอบถัดไป) เสียงยังไม่ได้ฟัง | — |
| 10 ธ.ค. 01:17 | กลุ่ม A + ป้าย ring-out ใหม่ (ยังไม่ commit) | ✅ WNS +2.849 ns, WHS +0.040 ns; BRAM 94/135, LUT 38,024/63,400 (60%) | เขียนลงบอร์ดแล้ว รอดูป้าย ring-out และฟังเสียง | `groupA_arena_top.bit` (เครื่อง lead) |
| 10 ธ.ค. 17:57 | surprise 5 แบบ + How to Play (ยังไม่ commit) | ✅ WNS +2.626 ns, WHS +0.072 ns; BRAM 94/135, LUT 39,590/63,400 (62%) | เขียนลงบอร์ดแล้ว lead ลองเล่นแล้วยังไม่เจอจุดที่ต้องแก้ (ยังไม่ได้ติ๊ก checklist ทีละข้อ) | `events2_arena_top.bit` (เครื่อง lead) |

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
