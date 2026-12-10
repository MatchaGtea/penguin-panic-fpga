# Interface contract

ไฟล์นี้สรุปสัญญาระหว่างโมดูล **ต้นฉบับจริงคือ port list ใน `rtl/*.sv`** ถ้าต้องเปลี่ยน ให้แจ้ง lead

## ข้อตกลงกลาง

| เรื่อง | ค่า |
|---|---|
| Clock | `pixel_clock` 25.2 MHz ตัวเดียว |
| `tick` | สูง 1 clock ต่อเฟรม ที่ `h==0 && v==480` |
| จอ | `h` 0..799, `v` 0..524, มองเห็น 640x480 |
| Video latency | สีของพิกเซล `(h,v)` ออกหลังจากนั้น **2 clock** (`arena_top` ดีเลย์ sync ให้ตรง) |
| ลำดับชั้นภาพ | `menu_on` > `hud_on` > `arena_video` |
| ผู้เล่นใน vector | `{P2, P1}` บิตล่างคือ P1 |
| พิกัด | **โลก = พิกัดเกมเว็บ x2**, signed 12 บิต, y ชี้ลง, `p_x,p_y` = มุมซ้ายบนของเพนกวิน 32x40 |
| กล้อง | `screen = (world - camera) * 256/camera_span + (320,240)` |
| กล่องอาวุธ | 32x30, มุมซ้ายบน `(crate_x, crate_y)` |
| ความเร็ว | หน่วย 1/16 พิกเซลต่อเฟรม |
| กระสุน | 8 ช่อง, 0..3 เริ่มจาก P1, 4..7 จาก P2, `shot_x,y` = จุดกลางกระสุน |
| ปุ่ม | `[5:0]` P1, `[11:6]` P2: left, right, up, down, shoot, dash |
| reset | `reset` = ยังไม่ lock clock · `new_match` = พัลส์เริ่มแมตช์ใหม่ · `clear_match` = SW0 |

ค่าคงที่ทั้งหมดอยู่ใน [`rtl/penguin_pkg.sv`](../rtl/penguin_pkg.sv)

## ลำดับในหนึ่งเฟรม

1. `tick` มาถึง: `screen_fsm` อาจเปลี่ยนหน้าจอ, ถ้า `running` เกมคำนวณ 1 ก้าว
2. `weapon_system` ตอบ `fire` แบบ combinational ใน clock เดียวกัน
3. การโดนตีถูกเก็บใน `combat_rules` แล้วมีผลในเฟรมถัดไป
4. `key_decoder` ล้าง `keys_pressed`

## โมดูลของเพื่อน
### `screen_fsm`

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

### `arena_config`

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

### `weapon_system`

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
    output wire [2:0]  crate_type,
    output logic       crate_golden,    // (10 ธ.ค.) กล่องบนจอเป็นกล่องทอง
    output wire  [1:0] overcharge       // (10 ธ.ค.) 8 วินาทีหลังเก็บกล่องทอง: ยิงเร็ว 2 เท่า, แรงกระแทก 1.375 เท่า
);
```

เพิ่ม 10 ธ.ค. (lead): `input crate_rush` (sudden death: กล่องมาเร็ว 2 เท่า),
`input golden_crate` (พัลส์ 1 เฟรม: Golden Fish ปล่อยกล่องทองทันที ถ้ามีกล่องบนจออยู่แล้วกล่องนั้นกลายเป็นทอง)

### `weapon_table`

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

### `arena_maps`

```systemverilog
module arena_maps (
    input  wire [1:0]   map_id,
    // up to 12 platforms; a platform is a horizontal surface
    output wire [11:0]  plat_valid,
    output wire [11:0]  plat_drop,        // 1 = can jump up / drop through
    output wire [143:0] plat_x0, plat_x1, // left and right end, 12 bits each
    output wire [143:0] plat_y,           // surface height (feet stand here)
    output logic [23:0] spawn_x, spawn_y, // {P2, P1} penguin TOP-LEFT
    output logic signed [11:0] kill_left, kill_right, kill_bottom,
    // pushable floe (Stone Floe only)
    output logic        has_floe,
    output logic signed [11:0] floe_start_x, floe_min_x, floe_max_x, floe_y, floe_w,
    // rising wind (Ice Cavern only)
    output logic        has_wind,
    output logic signed [11:0] wind_x0, wind_x1, wind_top, wind_bottom,
    // weapon crate spawn points
    input  wire [2:0]   crate_slot,
    output logic [9:0]  crate_spawn_x,
    output logic [9:0]  crate_floor_y     // crate top when resting
);
```

### `class_table`

```systemverilog
module class_table (
    input  wire [1:0]  class_id,          // 0 Agile, 1 Heavy, 2 High Jumper
    output logic [7:0] walk_max,
    output logic [7:0] jump_vel,
    output logic [7:0] air_jump_vel,
    output logic [3:0] gravity,
    output logic [7:0] max_fall,
    output logic [7:0] glide_fall,        // max fall while holding jump
    output logic [5:0] kb_scale,          // 16 = normal, less = heavier
    output logic [7:0] dash_cooldown      // frames
);
```

### `hud_video`

```systemverilog
module hud_video (
    input  wire        clk,
    input  wire        tick,
    input  wire [9:0]  h, v,
    input  wire [2:0]  screen,
    input  wire [1:0]  class_p1, class_p2,
    input  wire [3:0]  p_lives,         // {P2, P1}, 2 bits each, 0..3
    input  wire [15:0] p_percent,       // {P2, P1}, 8 bits each, 0..180
    input  wire [1:0]  p_dash_ready, p_skill_ready,
    input  wire [5:0]  weapon_id,       // {P2, P1}
    input  wire [11:0] ammo,            // {P2, P1}, 6 bits each, 0 = unlimited
    output wire        hud_on,          // 1 = this pixel belongs to the HUD
    output wire [11:0] rgb
);
```

### `menu_video`

```systemverilog
module menu_video (
    input  wire        clk,
    input  wire        tick,
    input  wire [9:0]  h, v,
    input  wire [2:0]  screen,          // penguin_pkg::SCR_*
    input  wire [1:0]  countdown,
    input  wire [1:0]  cursor_p1, cursor_p2,
    input  wire [1:0]  ready,
    input  wire [1:0]  result_cursor,
    input  wire [1:0]  map_id,
    input  wire [1:0]  class_p1, class_p2,
    input  wire [1:0]  winner,
    input  wire [3:0]  p_lives,         // {P2, P1}, for the result screen
    output logic       menu_on,         // 1 = this pixel belongs to a menu
    output logic [11:0] rgb
);
```

## ROM รูปภาพ (lead, ข้อมูลจาก `tools/art_convert.py`)

ทุกตัวตอบหลัง input 1 clock

### `arena_art`

```systemverilog
module arena_art (
    input  wire        clk,
    input  wire [1:0]  map_id,
    input  wire [8:0]  scene_x,         // 0..329 (world x / 4)
    input  wire [7:0]  scene_y,         // 0..174 (world y / 4)
    output wire [11:0] color            // valid ONE clock after the address
);
```

### `sprite_art`

```systemverilog
module sprite_art (
    input  wire        clk,
    input  wire [1:0]  a_class,
    input  wire        a_p2,
    input  wire [2:0]  a_pose, a_frame,
    input  wire [4:0]  a_u, a_v,
    output wire        a_opaque,
    output wire [11:0] a_color,
    input  wire [1:0]  b_class,
    input  wire        b_p2,
    input  wire [2:0]  b_pose, b_frame,
    input  wire [4:0]  b_u, b_v,
    output wire        b_opaque,
    output wire [11:0] b_color
);
```

### `gun_art`

```systemverilog
module gun_art (
    input  wire        clk,
    input  wire [2:0]  a_weapon,
    input  wire        a_recoil,
    input  wire [4:0]  a_u,
    input  wire [3:0]  a_v,
    output wire        a_opaque,
    output wire [11:0] a_color,
    input  wire [2:0]  b_weapon,
    input  wire        b_recoil,
    input  wire [4:0]  b_u,
    input  wire [3:0]  b_v,
    output wire        b_opaque,
    output wire [11:0] b_color
);
```

### `prop_art`

```systemverilog
module prop_art (
    input  wire        clk,
    input  wire        parachute,
    input  wire [1:0]  frame,
    input  wire [4:0]  u,
    input  wire [5:0]  v,
    output wire        opaque,
    output wire [11:0] color
);
```

### `hud_art`

```systemverilog
module hud_art (
    input  wire        clk,
    input  wire        is_weapon,
    input  wire [2:0]  index,
    input  wire        is_p2,
    input  wire [4:0]  x, y,            // inside the picture, top-left = 0,0
    output wire        opaque,
    output wire [11:0] color
);
```

### `menu_art`

```systemverilog
module menu_art (
    input  wire        clk,
    input  wire [1:0]  kind,
    input  wire [1:0]  index,
    input  wire [7:0]  x, y,
    output wire        opaque,
    output wire [11:0] color,
    input  wire [7:0]  bg_x, bg_y,   // พื้นหน้า Title: 0..159, 0..119
    output wire [11:0] bg_color
);
```

`bg_x, bg_y → bg_color` เป็นช่องอ่านที่สองสำหรับภาพพื้นหน้า Title โดยเฉพาะ (ภาพเดียวกับ kind 3, ทึบทุกจุด, ช้า 1 clock เท่ากัน) ใช้คู่กับ kind 2 เพื่อวาดโลโก้ทับพื้นได้ด้วย instance เดียว · บนจอ VGA ต่อ `bg_x = h[9:2]`, `bg_y = v[9:2]`

## โมดูลวาดสนามและกล้อง

### `arena_video`

```systemverilog
module arena_video (
    input  wire         clk,
    input  wire         tick,
    input  wire [9:0]   h, v,
    input  wire [1:0]   map_id,
    input  wire [1:0]   class_p1, class_p2,
    // camera
    input  wire signed [11:0] camera_x, camera_y,
    input  wire [8:0]   camera_span,    // 256 = 1:1, smaller = zoomed in
    // map geometry
    input  wire [11:0]  plat_valid,
    input  wire [143:0] plat_x0, plat_x1, plat_y,
    input  wire         has_floe,
    input  wire signed [11:0] floe_x, floe_y, floe_w,
    input  wire         has_wind,
    input  wire signed [11:0] wind_x0, wind_x1, wind_top, wind_bottom,
    // penguins, {P2, P1}
    input  wire [23:0]  p_x, p_y,
    input  wire [1:0]   p_face, p_visible, p_hurt, p_chilled, p_shockwave, p_flap,
    input  wire [5:0]   p_anim,         // penguin_pkg::ANIM_*
    // projectiles
    input  wire [95:0]  shot_x, shot_y,
    input  wire [7:0]   shot_visible, shot_flash, shot_right,
    input  wire [23:0]  shot_kind,
    // weapons and crate
    input  wire [5:0]   weapon_id,
    input  wire         crate_visible, crate_falling,
    input  wire [9:0]   crate_x, crate_y,
    input  wire [2:0]   crate_type,
    output logic [11:0] rgb
);
```

### `arena_camera`

```systemverilog
module arena_camera (
    input  wire        clk,
    input  wire        reset,           // reset or new match
    input  wire        tick,            // one clock per advancing frame
    input  wire [23:0] p_x, p_y,        // {P2, P1}
    output logic signed [11:0] camera_x, camera_y,   // world point at centre
    output logic [8:0] camera_span      // 256 = 1:1, smaller = zoomed in
);
```

## โมดูล core (lead)

### `arena_game`

```systemverilog
module arena_game (
    input  wire         clk,
    input  wire         reset,
    input  wire         tick,
    input  wire         play_enable,    // screen_fsm: battle is running
    input  wire         new_match,      // screen_fsm: one-clock pulse
    input  wire [11:0]  keys_held, keys_pressed,
    input  wire [1:0]   class_p1, class_p2,
    // arena_maps
    input  wire [11:0]  plat_valid, plat_drop,
    input  wire [143:0] plat_x0, plat_x1, plat_y,
    input  wire [23:0]  spawn_x, spawn_y,
    input  wire signed [11:0] kill_left, kill_right, kill_bottom,
    input  wire         has_floe,
    input  wire signed [11:0] floe_start_x, floe_min_x, floe_max_x, floe_y, floe_w,
    input  wire         has_wind,
    input  wire signed [11:0] wind_x0, wind_x1, wind_top, wind_bottom,
    // weapon_system
    input  wire [1:0]   fire,
    input  wire [5:0]   weapon_id,
    output wire [1:0]   want_fire,
    output wire [5:0]   free_slots,
    output wire [1:0]   respawn,        // lost a life: back to Pulse
    output wire [1:0]   can_pickup,
    output wire         running,        // match is advancing
    // players, {P2, P1}
    output wire [23:0]  p_x, p_y,
    output wire [1:0]   p_face, p_visible, p_hurt, p_chilled,
    output wire [1:0]   p_shockwave, p_flap, p_dash_ready, p_skill_ready,
    output wire [5:0]   p_anim,
    output wire [3:0]   p_lives,
    output wire [15:0]  p_percent,
    // projectiles
    output wire [95:0]  shot_x, shot_y,
    output wire [7:0]   shot_visible, shot_flash, shot_right,
    output wire [23:0]  shot_kind,
    output wire signed [11:0] floe_x,
    // result
    output wire         match_over,
    output wire [1:0]   winner
);
```

### `keyboard_rx`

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

### `key_decoder`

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

### `vga_timing`

```systemverilog
module vga_timing (
    input  wire        clk,
    output logic [9:0] h = 10'd0,
    output logic [9:0] v = 10'd0,
    output wire        blank,
    output wire        hsync_n,
    output wire        vsync_n,
    output wire        tick       // one clock per frame, first line below picture
);
```

### `reset_sync`

```systemverilog
module reset_sync (
    input  wire  clk,
    input  wire  locked,
    input  wire  sw0,
    output wire  reset,
    output wire  clear_match
);
```

### `font_rom`

```systemverilog
module font_rom (
    input  wire        clk,
    input  wire [6:0]  ascii,
    input  wire [2:0]  row,     // 0 = top
    output logic [7:0] bits     // bits[7] = leftmost pixel
);
```

## Polar surprises และ game feel (lead, 10 ธ.ค.)

ทุกบล็อกเปลี่ยนค่าเฉพาะตอน `update` (= `tick && running`) และส่งออกจาก register จึงไม่อยู่บนเส้นทาง timing ของฟิสิกส์

| โมดูล | หน้าที่ | สัญญาณสำคัญ |
|---|---|---|
| `match_events` | Sudden Death, ตัวสุ่ม surprise (เริ่ม 10.5 วิ แล้วทุก 12–16 วิ ไม่ซ้ำตัวล่าสุด), Low Gravity 8 วิ, Blizzard 7 วิ, hitstop, จอสั่น, ป้าย, เสียง | `freeze`, `low_gravity`, `blizzard[1:0]` = {ไปทางซ้าย, กำลังพัด}, `ev_start[4:0]` (บิต `EV_*` ค้างจนเฟรมที่เกมเดินถัดไป), `banner[3:0]` (`BAN_*`), `shake[3:0]`, `random[7:0]` |
| `crack_ice` | Cracking Ice: สุ่ม platform ที่ลอดได้ สั่น 96 เฟรม แตก 270 เฟรม แล้วกลับมา | `broken[11:0]` (ส่งเข้าฟิสิกส์เป็น `plat_valid & ~broken` ผ่าน register), `index[3:0]`, `state[1:0]` 0 ปกติ 1 กำลังร้าว 2 แตก |
| `orca_event` | Orca Ambush: เตือน 63 เฟรม แล้ววาฬกระโดดข้ามช่องกลาง (x 660) จากทะเล (y 612) โดนคน = kb 203, lift 93, +25 %, stun 20 ครั้งเดียวต่อการกระโดด | `warning`, `leaping`, `orca_x/y` (จุดกลาง, world px), `moving_left`, `hit[1:0]`, `hit_right[1:0]` |
| `orca_art` | รูปวาฬ 2 เฟรม 56 x 32 จาก `mem/orca.mem` (1 clock latency เหมือน `prop_art`) | |
| `snow_overlay` | หิมะตก 2 ชั้น จากตำแหน่งพิกเซลและตัวนับเฟรม (ไม่ใช้หน่วยความจำ), เอียงตาม Blizzard | `snow_on`, `color` (2 clock latency) |
| `sound_fx` | เสียง 1 เสียง square/noise ออกช่อง mono (`AUD_PWM` open drain, `AUD_SD`), SW1 ปิดเสียง | |

`arena_game` รวมแรงที่จะกระทบผู้เล่นในเฟรมถัดไป (`push_*`) จาก `combat_rules` × 1.375 ถ้าคู่แข่ง overcharge หรือแรงของวาฬ
แล้วส่งเข้า `player_physics` (`imp_*`) พอร์ตใหม่ของ `player_physics`: `sudden` (ดัน % ขึ้นเป็นอย่างน้อย 100), `blizzard[1:0]` (เลื่อนตำแหน่ง 8/16 px ต่อเฟรมกลางอากาศ, 5/16 บนพื้น)

`arena_video` พอร์ตใหม่: `crate_golden`, `overcharge` (กระสุนสีทอง), `crack_index`, `crack_state`, `orca_warning`, `orca_leaping`, `orca_left`, `orca_x`, `orca_y`
`menu_video`: `banner[3:0]` วาดป้ายกลางบนระหว่าง battle, หน้า pause 4 ปุ่มใช้ `result_cursor` (`PAUSE_*`)
