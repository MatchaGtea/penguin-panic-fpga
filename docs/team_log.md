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

## 2. การเปลี่ยน UI (เมนู, HUD, ภาพ, ข้อความ)

| ใคร | หน้าจอ | ก่อน → หลัง | ภาพ (path ใน `docs/screens/` หรือ `docs/images/`) |
|---|---|---|---|
| Pannatorn (lead) | เลือกตัวละคร | "A/D OR < > TO SELECT" + "SHIFT TO READY" 2 บรรทัดชิดขอบล่าง → "P1 A/D+SHIFT" ซ้าย / "P2 < >+SHIFT" ขวา บรรทัดเดียว | `docs/screens/03-char-select.png` (ก่อน: commit `d1f180a`) |
| Pannatorn (lead) | Countdown | "GET READY!" ขาวทับแผนที่ → CYAN บนกรอบเข้ม | `docs/screens/04-countdown.png` |
| Pannatorn (lead) | Battle HUD | ป้าย DASH ทับกรอบอาวุธ, กล่องแคบกว่าป้าย → กล่องกว้างเท่าป้าย ไม่ทับกัน | `docs/screens/05`–`16`, `17-pause.png` |
| Pannatorn (lead) | Result (ภาพแกลเลอรีเท่านั้น) | GAME OVER + แท่นว่าง → P1 WINS! + เพนกวินบนแท่น | `docs/screens/18-result.png` |

## 3. บิลด์และเขียนลงบอร์ด

| วันเวลา | commit ของ `team/board-test` | timing ผ่านไหม (WNS) | ผลบนบอร์ด | ไฟล์ `.bit` ที่ใช้ได้ล่าสุดเก็บไว้ที่ |
|---|---|---|---|---|
| 9 ธ.ค. | release `board-test-2026-12-08` (ไม่ได้บิลด์เอง) | ตาม release | **ภาพขึ้นบนจอจริงเป็นครั้งแรก** title → map vote → เลือกตัวละคร → countdown → battle → pause ภาพตรงกับ sim ทุกหน้า (lead ดูด้วยตา) หมายเหตุ: ถ้าบอร์ดรีเซ็ต/ปิดเปิด จะขึ้น demo ของ Digilent จาก flash ต้องเขียน bit ใหม่ | release `board-test-2026-12-08` |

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
