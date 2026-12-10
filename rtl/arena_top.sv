// Penguin Panic top level for the Nexys A7-100T.  Owner: lead.
// Connects the blocks of the design; contains no game logic of its own.
module arena_top (
    input  wire        CLK100MHZ,
    input  wire [1:0]  SW,                    // SW0 clear match, SW1 mute
    input  wire        PS2_CLK, PS2_DATA,     // USB keyboard on J5
    output logic [3:0] VGA_R, VGA_G, VGA_B,
    output logic       VGA_HS, VGA_VS,
    // Board check without a monitor: [11:0] held keys (same as kbd_test),
    // [12] clock locked and out of reset, [15:13] screen number (SCR_*).
    output logic [15:0] LED,
    // Mono audio jack: AUD_PWM is open drain (0 = low, Z = released).
    output wire        AUD_PWM,
    output wire        AUD_SD
);
    import penguin_pkg::*;

    // ---------------- Clock, reset, video timing ------------------------
    wire pixel_clock, locked, reset, clear_match;
    arena_pixel_clock clock_gen (.clock100(CLK100MHZ), .pixel_clock(pixel_clock), .locked(locked));
    reset_sync resets (.clk(pixel_clock), .locked(locked), .sw0(SW[0]),
                       .reset(reset), .clear_match(clear_match));
    (* ASYNC_REG = "TRUE" *) logic [1:0] mute_sync = 2'b00;
    always_ff @(posedge pixel_clock) mute_sync <= {mute_sync[0], SW[1]};

    wire [9:0] h, v;
    wire blank, hsync_n, vsync_n, tick;
    vga_timing timing (.clk(pixel_clock), .h(h), .v(v), .blank(blank),
                       .hsync_n(hsync_n), .vsync_n(vsync_n), .tick(tick));

    // ---------------- Keyboard ------------------------------------------
    wire [7:0] scan_code;
    wire scan_valid, pause_pressed;
    wire [11:0] keys_held, keys_pressed;
    keyboard_rx keyboard (.clk(pixel_clock), .reset(reset), .ps2_clk(PS2_CLK),
                          .ps2_data(PS2_DATA), .scan_code(scan_code), .scan_valid(scan_valid));
    key_decoder keys (.clk(pixel_clock), .reset(reset), .tick(tick),
                      .scan_code(scan_code), .scan_valid(scan_valid),
                      .held(keys_held), .pressed(keys_pressed), .pause_pressed(pause_pressed));

    // ---------------- Menus and configuration ---------------------------
    wire [2:0] screen;
    wire play_enable, new_match, resolve_map, resolve_class, match_over;
    wire [1:0] countdown, cursor_p1, cursor_p2, ready, result_cursor, winner;
    wire [1:0] map_id, class_p1, class_p2;
    screen_fsm screens (
        .clk(pixel_clock), .reset(reset), .tick(tick), .clear_match(clear_match),
        .keys_held(keys_held), .keys_pressed(keys_pressed), .pause_pressed(pause_pressed),
        .match_over(match_over), .winner(winner), .screen(screen),
        .play_enable(play_enable), .new_match(new_match), .countdown(countdown),
        .cursor_p1(cursor_p1), .cursor_p2(cursor_p2), .ready(ready),
        .result_cursor(result_cursor), .resolve_map(resolve_map), .resolve_class(resolve_class)
    );
    arena_config config_i (
        .clk(pixel_clock), .reset(reset), .resolve_map(resolve_map),
        .resolve_class(resolve_class), .cursor_p1(cursor_p1), .cursor_p2(cursor_p2),
        .map_id(map_id), .class_p1(class_p1), .class_p2(class_p2)
    );

    // ---------------- Map geometry --------------------------------------
    wire [11:0] plat_valid, plat_drop;
    wire [143:0] plat_x0, plat_x1, plat_y;
    wire [23:0] spawn_x, spawn_y;
    wire signed [11:0] kill_left, kill_right, kill_bottom;
    wire has_floe, has_wind;
    wire signed [11:0] floe_start_x, floe_min_x, floe_max_x, floe_y, floe_w, floe_x;
    wire signed [11:0] wind_x0, wind_x1, wind_top, wind_bottom;
    wire [2:0] crate_slot;
    wire [9:0] crate_spawn_x, crate_floor_y;
    arena_maps maps (
        .map_id(map_id), .plat_valid(plat_valid), .plat_drop(plat_drop),
        .plat_x0(plat_x0), .plat_x1(plat_x1), .plat_y(plat_y),
        .spawn_x(spawn_x), .spawn_y(spawn_y), .kill_left(kill_left),
        .kill_right(kill_right), .kill_bottom(kill_bottom), .has_floe(has_floe),
        .floe_start_x(floe_start_x), .floe_min_x(floe_min_x), .floe_max_x(floe_max_x),
        .floe_y(floe_y), .floe_w(floe_w), .has_wind(has_wind), .wind_x0(wind_x0),
        .wind_x1(wind_x1), .wind_top(wind_top), .wind_bottom(wind_bottom),
        .crate_slot(crate_slot), .crate_spawn_x(crate_spawn_x), .crate_floor_y(crate_floor_y)
    );

    // ---------------- Game and weapons ----------------------------------
    wire [1:0] fire, want_fire, respawn, can_pickup;
    wire [5:0] weapon_id, free_slots;
    wire [11:0] ammo;
    wire running, crate_visible, crate_falling;
    wire [9:0] crate_x, crate_y;
    wire [2:0] crate_type;
    wire sudden, low_gravity;
    wire [3:0] shake, sound_events;
    wire [3:0] banner;
    wire [1:0] blizzard, overcharge, crack_state;
    wire golden_crate, crate_golden, orca_warning, orca_leaping, orca_left;
    wire [3:0] crack_index;
    wire signed [11:0] orca_x, orca_y;
    wire [23:0] p_x, p_y, shot_kind;
    wire [1:0] p_face, p_visible, p_hurt, p_chilled, p_shockwave, p_flap;
    wire [1:0] p_dash_ready, p_skill_ready;
    wire [5:0] p_anim;
    wire [3:0] p_lives;
    wire [15:0] p_percent;
    wire [95:0] shot_x, shot_y;
    wire [7:0] shot_visible, shot_flash, shot_right;

    arena_game game (
        .clk(pixel_clock), .reset(reset), .tick(tick), .play_enable(play_enable),
        .new_match(new_match), .keys_held(keys_held), .keys_pressed(keys_pressed),
        .class_p1(class_p1), .class_p2(class_p2),
        .plat_valid(plat_valid), .plat_drop(plat_drop), .plat_x0(plat_x0),
        .plat_x1(plat_x1), .plat_y(plat_y), .spawn_x(spawn_x), .spawn_y(spawn_y),
        .kill_left(kill_left), .kill_right(kill_right), .kill_bottom(kill_bottom),
        .has_floe(has_floe), .floe_start_x(floe_start_x), .floe_min_x(floe_min_x),
        .floe_max_x(floe_max_x), .floe_y(floe_y), .floe_w(floe_w), .has_wind(has_wind),
        .wind_x0(wind_x0), .wind_x1(wind_x1), .wind_top(wind_top), .wind_bottom(wind_bottom),
        .fire(fire), .weapon_id(weapon_id), .overcharge(overcharge),
        .want_fire(want_fire), .free_slots(free_slots),
        .respawn(respawn), .can_pickup(can_pickup), .running(running),
        .p_x(p_x), .p_y(p_y), .p_face(p_face), .p_visible(p_visible), .p_hurt(p_hurt),
        .p_chilled(p_chilled), .p_shockwave(p_shockwave), .p_flap(p_flap),
        .p_dash_ready(p_dash_ready), .p_skill_ready(p_skill_ready), .p_anim(p_anim),
        .p_lives(p_lives), .p_percent(p_percent), .shot_x(shot_x), .shot_y(shot_y),
        .shot_visible(shot_visible), .shot_flash(shot_flash), .shot_right(shot_right),
        .shot_kind(shot_kind), .floe_x(floe_x), .match_over(match_over), .winner(winner),
        .sudden(sudden), .low_gravity(low_gravity), .shake(shake), .banner(banner),
        .sound_events(sound_events), .blizzard(blizzard), .golden_crate(golden_crate),
        .crack_index(crack_index), .crack_state(crack_state),
        .orca_warning(orca_warning), .orca_leaping(orca_leaping), .orca_left(orca_left),
        .orca_x(orca_x), .orca_y(orca_y)
    );
    weapon_system weapons (
        .clk(pixel_clock), .reset(reset || new_match), .tick(tick), .running(running),
        .crate_rush(sudden), .golden_crate(golden_crate), .p_x(p_x), .p_y(p_y), .can_pickup(can_pickup), .respawn(respawn),
        .want_fire(want_fire), .free_slots(free_slots), .crate_spawn_x(crate_spawn_x),
        .crate_floor_y(crate_floor_y), .crate_slot(crate_slot), .fire(fire),
        .weapon_id(weapon_id), .ammo(ammo), .crate_visible(crate_visible),
        .crate_falling(crate_falling), .crate_x(crate_x), .crate_y(crate_y),
        .crate_type(crate_type), .crate_golden(crate_golden), .overcharge(overcharge)
    );

    // ---------------- Video layers --------------------------------------
    wire signed [11:0] camera_x, camera_y;
    wire [8:0] camera_span;
    arena_camera camera (
        .clk(pixel_clock), .reset(reset || new_match), .tick(tick && running),
        .p_x(p_x), .p_y(p_y), .camera_x(camera_x), .camera_y(camera_y),
        .camera_span(camera_span)
    );
    // Screen shake: a few world pixels, alternating each frame, fading out.
    // Registered here so the pixel path still starts from a flip-flop.
    wire signed [11:0] shake_amp = $signed({9'd0, shake[3:1]});
    logic [1:0] shake_flip = 2'b00;
    logic signed [11:0] view_cam_x, view_cam_y;
    always_ff @(posedge pixel_clock) begin
        if (tick) shake_flip <= shake_flip + 2'd1;
        view_cam_x <= camera_x + (shake_flip[0] ? shake_amp : -shake_amp);
        view_cam_y <= camera_y + (shake_flip[1] ? (shake_amp >>> 1) : -(shake_amp >>> 1));
    end

    wire [11:0] world_rgb, hud_rgb, menu_rgb;
    wire hud_on, menu_on;
    arena_video world (
        .clk(pixel_clock), .tick(tick), .h(h), .v(v), .map_id(map_id),
        .class_p1(class_p1), .class_p2(class_p2), .camera_x(view_cam_x), .camera_y(view_cam_y),
        .camera_span(camera_span), .plat_valid(plat_valid), .plat_x0(plat_x0),
        .plat_x1(plat_x1), .plat_y(plat_y), .has_floe(has_floe), .floe_x(floe_x),
        .floe_y(floe_y), .floe_w(floe_w), .has_wind(has_wind), .wind_x0(wind_x0),
        .wind_x1(wind_x1), .wind_top(wind_top), .wind_bottom(wind_bottom),
        .p_x(p_x), .p_y(p_y), .p_face(p_face), .p_visible(p_visible), .p_hurt(p_hurt),
        .p_chilled(p_chilled), .p_shockwave(p_shockwave), .p_flap(p_flap), .p_anim(p_anim),
        .shot_x(shot_x), .shot_y(shot_y), .shot_visible(shot_visible),
        .shot_flash(shot_flash), .shot_right(shot_right), .shot_kind(shot_kind),
        .weapon_id(weapon_id), .crate_visible(crate_visible), .crate_falling(crate_falling),
        .crate_x(crate_x), .crate_y(crate_y), .crate_type(crate_type),
        .crate_golden(crate_golden), .overcharge(overcharge),
        .crack_index(crack_index), .crack_state(crack_state),
        .orca_warning(orca_warning), .orca_leaping(orca_leaping), .orca_left(orca_left),
        .orca_x(orca_x), .orca_y(orca_y), .rgb(world_rgb)
    );
    hud_video hud (
        .clk(pixel_clock), .tick(tick), .h(h), .v(v), .screen(screen),
        .class_p1(class_p1), .class_p2(class_p2), .p_lives(p_lives), .p_percent(p_percent),
        .p_dash_ready(p_dash_ready), .p_skill_ready(p_skill_ready),
        .weapon_id(weapon_id), .ammo(ammo), .hud_on(hud_on), .rgb(hud_rgb)
    );
    menu_video menus (
        .clk(pixel_clock), .tick(tick), .h(h), .v(v), .screen(screen),
        .countdown(countdown), .cursor_p1(cursor_p1), .cursor_p2(cursor_p2),
        .ready(ready), .result_cursor(result_cursor), .banner(banner), .map_id(map_id),
        .class_p1(class_p1), .class_p2(class_p2), .winner(winner), .p_lives(p_lives),
        .menu_on(menu_on), .rgb(menu_rgb)
    );

    // Snow outdoors only (not inside the Ice Cavern), during play.
    wire snow_enable = (screen == SCR_BATTLE || screen == SCR_COUNTDOWN) && map_id != MAP_ICE_CAVERN;
    wire snow_on;
    wire [11:0] snow_rgb;
    snow_overlay snow (
        .clk(pixel_clock), .tick(tick), .enable(snow_enable), .blizzard(blizzard),
        .h(h), .v(v), .snow_on(snow_on), .color(snow_rgb)
    );

    // ---------------- Sound ---------------------------------------------
    wire aud_release;
    sound_fx sound (
        .clk(pixel_clock), .reset(reset), .tick(tick), .mute(mute_sync[1]),
        .screen(screen), .countdown(countdown), .keys_pressed(keys_pressed),
        .fire(fire), .match_events(sound_events),
        .aud_pwm_release(aud_release), .aud_sd(AUD_SD)
    );
    assign AUD_PWM = aud_release ? 1'bz : 1'b0;

    // ---------------- VGA output ----------------------------------------
    // Video layers answer 2 clocks after (h, v): delay sync and blank to
    // match, then register everything once at the pins.
    logic [1:0] blank_pipe = 2'b11, hs_pipe = 2'b11, vs_pipe = 2'b11;
    wire [11:0] pixel = menu_on ? menu_rgb : hud_on ? hud_rgb : snow_on ? snow_rgb : world_rgb;

    always_ff @(posedge pixel_clock) begin
        blank_pipe <= {blank_pipe[0], blank};
        hs_pipe <= {hs_pipe[0], hsync_n};
        vs_pipe <= {vs_pipe[0], vsync_n};
        VGA_HS <= hs_pipe[1];
        VGA_VS <= vs_pipe[1];
        {VGA_R, VGA_G, VGA_B} <= blank_pipe[1] ? 12'h000 : pixel;
        LED <= {screen, !reset, keys_held};
    end
endmodule
