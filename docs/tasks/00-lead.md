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
- [ ] หาเครื่อง Windows ติดตั้ง **Vivado ML Standard** (ฟรี เลือก device family Artix-7 และติดตั้ง cable driver) ใช้พื้นที่หลายสิบ GB และใช้เวลานาน
- [ ] (แนะนำ 6-7 ธ.ค.) smoke test บนบอร์ดด้วยโค้ดปัจจุบัน: เห็นสนาม เดินด้วยคีย์บอร์ด ตรวจ `build/timing.rpt`
- [ ] 8 ธ.ค. ดู PR แรกของทุกคน
- [ ] 11 ธ.ค. รวมงานตามลำดับ: Pinyapad → Chaiwat → Akarawit → Korn (หลัง merge แต่ละอันรัน `python3 sim/run.py all`)
- [ ] 11-13 ธ.ค. build + ลงบอร์ด + แก้บั๊กตาม checklist ของ Korn
- [ ] report / slide / วิดีโอ ≤ 7 นาที

## Build บนเครื่อง Windows

```bash
vivado -mode batch -source scripts/build.tcl
```

แล้ว Vivado → Hardware Manager → Open Target → Auto Connect → Program Device → `build/arena_top.bit`
เสียบคีย์บอร์ดช่อง USB HOST (J5) และสายโปรแกรมช่อง PROG (J6) · SW0 ต้องอยู่ตำแหน่งล่าง

## สิ่งที่ simulation ยังพิสูจน์ไม่ได้
- timing จริง (Vivado `timing.rpt`) · MMCM · คีย์บอร์ดตัวจริงผ่าน USB bridge · การกดพร้อมกัน 6 ปุ่ม · จอจริง

## ต้องตอบ Q&A ให้ได้ (อ่านโค้ดตัวเองให้เข้าใจก่อน)
- ภาพเก็บใน block RAM อย่างไร palette คืออะไร (`arena_art.sv`, `art_convert.py`)
- ทำไม state เกมเปลี่ยนเฉพาะ `tick` · fixed point คืออะไร · knockback % คำนวณอย่างไรโดยไม่หาร (`player_physics.sv`)
- ทำไมการโดนตีมีผลเฟรมถัดไป (`combat_rules.sv`) · ตรวจกระสุนทะลุตัวอย่างไร (`projectile_system.sv`)
- synchronizer และ metastability · parity ของ PS/2 · ทำไม VGA ต้องดีเลย์ sync ให้ตรง latency
