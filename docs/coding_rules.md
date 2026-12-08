# กฎการเขียนโค้ด

## โครงสร้าง
- 1 ไฟล์ 1 โมดูล ชื่อไฟล์ = ชื่อโมดูล ทุกไฟล์มีหัวคอมเมนต์: ทำอะไร ใครเป็นเจ้าของ
- แต่ละไฟล์มีเจ้าของคนเดียว (ดู `docs/tasks/`) อยากแก้ไฟล์คนอื่น → เปิด GitHub Issue
- port ของโมดูลที่ถูกต่อใน `arena_top.sv` / `arena_game.sv` ล็อกแล้ว

## วงจร
- clock เดียว: `pixel_clock` 25.2 MHz ห้ามสร้าง clock ใหม่ ใช้ enable (`tick`) แทน
- `always_ff @(posedge clk)` + `<=` สำหรับ register · `always_comb` + `=` สำหรับ combinational
- `always_comb` ต้องกำหนดค่าให้ครบทุกเส้นทาง (ไม่มี latch)
- สัญญาณจากนอกชิปต้องผ่าน synchronizer 2 ชั้น
- ห้าม `/` `%` กับตัวแปร, ห้าม `#delay` และ `initial` ใน `rtl/` (ยกเว้น `$readmemh` และค่าเริ่มต้นของ register)

## ภาษา
- ต้อง compile ได้ทั้ง Icarus Verilog `-g2012` และ Vivado
- port ห้ามเป็น unpacked array ใช้ vector ยาว: `[i*W +: W]` บิตล่างเป็น P1
- `import penguin_pkg::*;` เขียนภายในโมดูล
- ค่าคงที่จาก package ที่จะต่อเข้า port โมดูลลูก ให้ผ่าน `localparam` ก่อน
- ระวังคำสงวนที่ดูเหมือนชื่อธรรมดา: `inside`, `before`, `clocking`, `expect`, `matches`, `context`
- เครื่องหมาย: ถ้าตัวใดตัวหนึ่งใน expression เป็น unsigned ทั้ง expression จะเป็น unsigned ใช้ `$signed(...)`

## ก่อน push
```bash
python3 sim/run.py all
```
