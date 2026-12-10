# งานของ Pannatorn (lead) — core, รวมงาน, ลงบอร์ด

## เสร็จแล้ว (ผ่าน simulation, ยังไม่เคยลงบอร์ด)
- clock, reset, VGA timing, PS/2 keyboard 2 ผู้เล่น, font
- เกม: เดิน กระโดด ลงแท่น ยิง knockback % ชีวิต snowball / slam / gale flap + glide / dash / belly slide / floe / wind
- `arena_top`, XDC, build script, sim harness, stub ของเพื่อนทุกโมดูล
- ภาพ: ตัวแปลง `tools/art_convert.py`, ฉากหลัง 3 แมพในเกมแล้ว, ROM สไปรต์/ปืน/กล่อง/รูป HUD/รูปเมนู (รับมาจากงานของ Akarawit)

ไฟล์ของ lead: `penguin_pkg`, `arena_pixel_clock`, `reset_sync`, `vga_timing`, `keyboard_rx`, `key_decoder`, `font_rom`,
`player_physics`, `projectile_system`, `combat_rules`, `floe_ctrl`, `arena_game`, `arena_top`, `arena_art`, `sprite_art`, `gun_art`,
`prop_art`, `hud_art`, `menu_art`, `mem/`, `tools/`, `art/source/`, `constr/nexys_a7_100t.xdc`,
`scripts/build.tcl`, `docs/design/reference/`, `sim/run.py`, `sim/frame_dump.sv`, `sim/tb_game.sv`, `sim/ps2_keyboard.svh`

## ต้องทำ
- [ ] เชิญเพื่อน: GitHub repo → Settings → Collaborators → Add people
- [ ] ส่งไฟล์ `docs/tasks/0N-*.md` ให้แต่ละคน
- [x] หาเครื่อง Windows ติดตั้ง **Vivado ML Standard** (ฟรี เลือก device family Artix-7 และติดตั้ง cable driver) ใช้พื้นที่หลายสิบ GB และใช้เวลานาน
- [ ] (แนะนำ 6-7 ธ.ค.) smoke test บนบอร์ดด้วยโค้ดปัจจุบัน: เห็นสนาม เดินด้วยคีย์บอร์ด ตรวจ `build/timing.rpt`
      (8 ธ.ค.: timing ผ่าน, คีย์บอร์ดผ่าน, ยังไม่เห็นภาพ ดู `docs/board_checklist.md`)
- [ ] 8 ธ.ค. ดู PR แรกของทุกคน
- [ ] 11 ธ.ค. รวมงานตามลำดับ: Pinyapad → Chaiwat → Akarawit → Korn (หลัง merge แต่ละอันรัน `python3 sim/run.py all`)
- [ ] 11-13 ธ.ค. build + ลงบอร์ด + แก้บั๊กตาม checklist ของ Korn
- [ ] report / slide / วิดีโอ ≤ 7 นาที

## Build บนเครื่อง Windows

```bash
vivado -mode batch -source scripts/build.tcl
```

แล้วเขียนลงบอร์ดด้วย `vivado -mode batch -nojournal -nolog -source scripts/program.tcl -tclargs build/arena_top.bit`
(หรือ Vivado → Hardware Manager → Open Target → Auto Connect → Program Device)
เสียบคีย์บอร์ดช่อง USB HOST (J5) และสายโปรแกรมช่อง PROG (J6) · SW0 ต้องอยู่ตำแหน่งล่าง
ดูภาพบนจอ: ใช้จอที่มีช่อง VGA หรือตัวแปลง VGA→HDMI ที่มีสายไฟ USB เพราะช่อง VGA ของบอร์ดไม่จ่ายไฟ 5V

## สิ่งที่ simulation ยังพิสูจน์ไม่ได้ (สถานะ 9 ธ.ค.)
- ผ่านแล้ว: timing จริง (WNS ประมาณ +1.8 ถึง +3 ns แล้วแต่รอบบิลด์), MMCM, คีย์บอร์ดตัวจริงผ่าน USB bridge,
  Shift/Ctrl 4 ปุ่มพร้อมกัน, ปุ่มแบบเล่นจริงสองคน, ตัวเกมเดินครบทุกหน้าจอ (ดูจากไฟ LED)
- ยังไม่ได้ลอง: ภาพบนจอจริง และทุกอย่างที่ต้องดูจากจอ
- เจอบนบอร์ด: USB bridge ส่ง Shift ขวาเป็น `E0 59` (มาตรฐานคือ `59`) และถ้ากดค้างประมาณ 10 ปุ่ม คีย์บอร์ดจะปล่อยทุกปุ่ม

## ต้องตอบ Q&A ให้ได้ (อ่านโค้ดตัวเองให้เข้าใจก่อน)
- ภาพเก็บใน block RAM อย่างไร palette คืออะไร (`arena_art.sv`, `art_convert.py`)
- ทำไม state เกมเปลี่ยนเฉพาะ `tick` · fixed point คืออะไร · knockback % คำนวณอย่างไรโดยไม่หาร (`player_physics.sv`)
- ทำไมการโดนตีมีผลเฟรมถัดไป (`combat_rules.sv`) · ตรวจกระสุนทะลุตัวอย่างไร (`projectile_system.sv`)
- synchronizer และ metastability · parity ของ PS/2 · ทำไม VGA ต้องดีเลย์ sync ให้ตรง latency
- timing ไม่ผ่านครั้งแรก (WNS −28.8 ns) แก้อย่างไร: เดิมหาพื้นที่จะลงไล่ 12 แท่นต่อกันเป็นสาย เปลี่ยนเป็นเช็คทุกแท่นพร้อมกัน
  แล้วเลือกแท่นที่สูงสุด, รวมผลกระสุนแบบต้นไม้ 3 ชั้นแทนบวกต่อกัน 8 ครั้ง, เพิ่ม `phys_opt_design` (`player_physics.sv`, `projectile_system.sv`)
- ทำไมเกิดใหม่ช้าไป 1 เฟรม: `ring_out` ดูตำแหน่งปัจจุบัน (register) แทนตำแหน่งถัดไป เพื่อตัดสายยาวจากฟิสิกส์ไปกระสุน/อาวุธ
  ช้าแค่ 1/60 วินาที และเพนกวินอยู่นอกจออยู่แล้ว
- ทำไมยิง/สไลด์เป็น Shift/Ctrl: คีย์บอร์ด USB (boot protocol) ส่งปุ่มธรรมดาได้พร้อมกันแค่ 6 ปุ่ม ส่วน Shift/Ctrl/Alt
  ไปอยู่อีกไบต์หนึ่ง (modifier byte) จึงไม่กินโควตา ใน PS/2 Ctrl ขวาคือ `E0 14` ส่วน Ctrl ซ้ายคือ `14` decoder แยกด้วยบิต E0
  Shift ขวาบนบอร์ดนี้มาเป็น `E0 59` (อ่านจากจอ 7-segment ของ kbd_test) decoder จึงรับทั้ง `59` และ `E0 59`
- ทำไมไฟ LED ของเกมช่วยเทสได้: LD13–15 คือเลขหน้าจอของ `screen_fsm` เห็นว่าเกมเดินจาก title ถึง battle ได้โดยไม่ต้องมีจอ
- (10 ธ.ค.) hitstop ทำอย่างไร: `match_events` ดู % และชีวิตจาก register ของเฟรมก่อน ถ้า % เพิ่ม ≥ 10 หรือเสียชีวิต
  ตั้ง `freeze` 3 หรือ 5 เฟรม แล้ว `running = live && !freeze` หยุดทุกบล็อก (ฟิสิกส์ กระสุน อาวุธ กล้อง) แต่ภาพยังวาดต่อ
- (10 ธ.ค.) สุ่มอย่างไรในฮาร์ดแวร์: LFSR 16 บิตที่เดินทุก clock ไม่ reset จึงได้ค่าต่างกันทุกแมตช์ (ขึ้นกับเวลาที่คนกดปุ่ม)
  เลือก surprise ถัดไป = ตัวล่าสุด + 1..4 (วนใน 5) จึงไม่ซ้ำตัวเดิมและอีก 4 ตัวมีโอกาสเท่ากัน ไม่ต้องใช้ `%`
- (10 ธ.ค.) เสียงออกมาอย่างไร: ช่องเสียงของบอร์ดมี low-pass filter, `AUD_PWM` เป็น open drain (0 หรือปล่อยลอย)
  สร้างคลื่นสี่เหลี่ยมโดยนับครึ่งคาบ แล้ว PWM duty ต่ำ (48/256) เพื่อลดความดัง `AUD_SD` = 1 เปิดแอมป์ SW1 ปิดเสียง
- (10 ธ.ค.) หิมะไม่ใช้หน่วยความจำ: แบ่งจอเป็นช่อง 16 x 16 เอาเลขช่อง hash (คูณค่าคงที่) แล้วเลือกว่าช่องนั้นมีเกล็ดตรงไหน
  เลื่อนด้วยตัวนับเฟรม 2 ชั้นความเร็วต่างกัน
- (10 ธ.ค.) วาฬชนอย่างไรโดยไม่ใช้วงกลม: ใช้กล่อง |dx| < 48, |dy| < 40 แทนรัศมี (ไม่มีคูณหรือรากที่สอง)
- (10 ธ.ค.) platform แตกแล้วทำไม timing ไม่แย่ลง: `plat_valid & ~broken` ผ่าน register 1 ชั้นก่อนเข้าฟิสิกส์
- ทำไมนาฬิกา 25.2 MHz: VGA 640x480@60 ต้องการ 25.175 MHz (±0.5%) 25.0 MHz ต่ำไป 0.7% ได้ 59.5 Hz
  MMCM: 100 MHz × 31.5 ÷ 5 = VCO 630 MHz ÷ 25 = 25.2 MHz → 800 × 525 จุดต่อภาพ = 60.0 Hz
