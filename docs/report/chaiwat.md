# รายงานส่วนของ Chaiwat

## งานที่ทำ

รับผิดชอบตรรกะเมนู การโหวตแผนที่ การเลือกระดับตัวละคร และระบบอาวุธใน Penguin Panic โดยคง interface ที่ `arena_top` ใช้อยู่

- `screen_fsm` ควบคุม Title, Map Vote, Character Select, Countdown, Battle, Pause และ Result
- `arena_config` บันทึกแผนที่ที่ชนะโหวต และคลาสของผู้เล่นแต่ละคน
- `weapon_system` ควบคุมการยิง กระสุนคงเหลือ กล่องอาวุธ และการเก็บกล่อง
- `weapon_table` เป็น lookup table ของพารามิเตอร์อาวุธ ค่าเริ่มต้นจากตารางที่ให้มาในโปรเจกต์ยังคงเดิม และไม่ได้แก้ค่า Snowball ช่อง 7
- เพิ่ม `tb_screen_fsm.sv` และ `tb_weapon_system.sv` สำหรับตรวจพฤติกรรมสำคัญ

## แผนภาพ FSM

```mermaid
stateDiagram-v2
    [*] --> TITLE: reset
    TITLE --> MAP_VOTE: ผู้เล่นกด Shoot
    MAP_VOTE --> CHAR_SELECT: ผู้เล่นทั้งคู่ยืนยันแผนที่
    CHAR_SELECT --> COUNTDOWN: ผู้เล่นทั้งคู่ยืนยันคลาส
    COUNTDOWN --> BATTLE: ครบ 3, 2, 1, GO
    BATTLE --> PAUSE: pause_pressed
    PAUSE --> BATTLE: pause_pressed
    BATTLE --> RESULT: match_over
    RESULT --> COUNTDOWN: Rematch
    RESULT --> MAP_VOTE: Choose Again
    RESULT --> TITLE: Title
    MAP_VOTE --> MAP_VOTE: SW0 / ล้าง ready
    CHAR_SELECT --> MAP_VOTE: SW0 / ล้าง ready
```

แต่ละค่าของ Countdown แสดง 36 เฟรม ส่วน Result รับปุ่มหลังผ่านช่วงป้องกัน 30 เฟรม ปุ่มเมนูอ่านจาก `keys_pressed` ตอน `tick` เท่านั้น ทำให้การกดค้างไม่เลื่อน cursor หรือยืนยันซ้ำเอง การยืนยันล็อก cursor ของผู้เล่นคนนั้นไว้ และ Dash ยกเลิกการยืนยันได้

![ภาพตัวอย่างหน้าจอเกมช่วง Battle จากเกมต้นแบบ ใช้เป็นภาพอ้างอิงหน้าตา](../design/reference/flow-06a-basic.png)

## การตัดสินใจด้านการออกแบบ

### โหวตแผนที่

เมื่อ cursor ของทั้งสองคนตรงกัน จะเลือกแผนที่นั้นโดยตรง หากไม่ตรงกัน `arena_config` จะเลือกจาก cursor หนึ่งในสองด้วย bit 6 ของ free-running counter ซึ่งนับตลอดเวลา ไม่ได้เริ่มนับใหม่เมื่อเข้าหน้าโหวต การใช้บิตระดับเฟรมทำให้ผลเปลี่ยนไปตามเวลาที่ผู้เล่นยืนยัน แทนที่จะเลือกฝั่งเดิมซ้ำเพราะ counter นับเร็วทุก clock

### การยิงและกระสุน

`fire` เป็น combinational ตามสัญญา interface: จะสูงเมื่อเกมกำลังเดิน ผู้เล่นต้องการยิง cooldown เป็นศูนย์ และมีช่องกระสุนพอสำหรับจำนวน pellets ของอาวุธนั้น จากนั้นเมื่อ `tick` มาถึงจึงอัปเดต cooldown และ ammo ด้วย sequential logic กระสุน Pulse มี ammo เป็นศูนย์ซึ่งหมายถึงไม่จำกัด เมื่อกระสุนอาวุธอื่นหมด จะกลับไปใช้ Pulse ส่วน Snowball มี cooldown ขั้นต่ำหนึ่งเฟรมเพื่อไม่ให้ค่า gap ศูนย์ทำให้ตัวนับ underflow

### กล่องอาวุธ

LFSR สร้างลำดับสำหรับเลือกตำแหน่งเกิด ชนิดอาวุธ และเวลารอกล่องถัดไป ระบบเลือก slot ก่อน แล้วจึงอ่านตำแหน่งจาก `arena_maps` ในเฟรมถัดไป เพื่อให้พิกัดที่ latch ตรงกับ slot ใหม่ กล่องเริ่มที่ y=20 และตกทีละ 2 พิกเซลต่อเฟรมจนถึงพื้น เก็บได้เมื่อกรอบผู้เล่นซ้อนกับกรอบกล่อง รวมถึงระหว่างกล่องตก หาก P1 และ P2 ซ้อนพร้อมกัน P1 จะได้กล่องตามลำดับความสำคัญในสเปก ตัวนับและ cooldown หยุดเมื่อ `running=0`

## ค่าพารามิเตอร์อาวุธ

พารามิเตอร์มาจาก `weapon_table.sv` ที่มีอยู่แล้วใน repo ก่อนเริ่มงาน ค่า gap และจำนวนกระสุนต่อ crate ช่วยกำหนดจังหวะกับจำนวนครั้งที่ยิงได้ ส่วน speed, lifetime, recoil, knockback, lift, percent และ stun ถูกส่งให้ game logic ใช้ต่อ

| อาวุธ | Gap (เฟรม) | Pellets | Ammo ต่อกล่อง |
|---|---:|---:|---:|
| Pulse | 13 | 1 | ไม่จำกัด |
| Rapid | 5 | 1 | 22 |
| Heavy Gun | 26 | 1 | 7 |
| Railgun | 35 | 1 | 6 |
| Launcher | 38 | 1 | 6 |
| Machine Gun | 4 | 1 | 34 |
| Shotgun | 29 | 3 | 7 |
| Snowball | 0 ในตาราง | 1 | ใช้ความสามารถของคลาส ไม่ใช่กล่อง |

## ปัญหาที่พบและวิธีแก้

- **ปุ่มกดค้างอาจยืนยันซ้ำ:** อ่าน `keys_pressed` เฉพาะเมื่อ `tick` และเก็บสถานะ ready แยกผู้เล่น พร้อม test ที่ยืนยันการล็อกและการยกเลิกด้วย Dash
- **พัลส์ resolve ถูกอ่านคนละ clock กับการเปลี่ยนหน้า:** สร้าง `resolve_map`, `resolve_class` และ `new_match` เป็น one-clock pulse และคง cursor ของหน้าที่เพิ่งยืนยันไว้ตลอด cycle ของ pulse เพื่อให้ `arena_config` จับค่าที่ถูกต้อง
- **ตำแหน่งกล่องไม่ตรง slot ที่สุ่ม:** แยกการเลือก slot และการ latch พิกัดเป็นคนละเฟรมเพื่อให้ `arena_maps` มีเวลาตอบค่าของ slot ใหม่
- **การเก็บพร้อมกันและขณะกล่องตก:** ตรวจกรอบชนก่อนขั้นตอนการตก และให้ P1 ชนะเมื่อชนพร้อมกัน
- **ความแตกต่างของ path ภาษาไทยกับ Icarus บน Windows:** Icarus แปลง path ที่มีอักษรไทยเป็น `?` ตอน compile จึงรันชุดจำลองจากสำเนาชั่วคราวใน path ASCII โดยใช้ source ชุดเดียวกัน

## การทดสอบ

ทดสอบด้วย `python sim/run.py all` และ Icarus Verilog 12 ที่ติดตั้งใน `C:\iverilog\bin`. ชุดทดสอบครอบคลุมการไหลของ FSM, การยืนยันและยกเลิก, Countdown, Pause/Resume, Result guard, การยิง Pulse, การเกิดและเก็บกล่อง, ammo หมด, respawn และการหยุดเมื่อ pause
