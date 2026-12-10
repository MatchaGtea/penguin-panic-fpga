// The match: connects two players, bullets, hits and the floe, and decides
// the winner. Owner: lead.  Port meanings: docs/interfaces.md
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
    input  wire [1:0]   overcharge,     // Golden Fish: this player's hits push 1.375 x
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
    output wire [1:0]   winner,
    // match_events: sudden death, surprises, hitstop, shake, banners, sound
    output wire         sudden,
    output wire         low_gravity,
    output wire [3:0]   shake,
    output wire [3:0]   banner,
    output wire [3:0]   sound_events,   // {alert, ring-out, heavy hit, hit}
    output wire [1:0]   blizzard,       // {to the left, blowing}
    output wire         golden_crate,   // Golden Fish begins: weapon_system makes a gold crate
    output wire [3:0]   crack_index,    // Cracking Ice: platform and state for the picture
    output wire [1:0]   crack_state,
    output wire         orca_warning, orca_leaping, orca_left,
    output wire signed [11:0] orca_x, orca_y
);
    import penguin_pkg::*;

    wire clear = reset || new_match;
    assign match_over = p_lives[1:0] == 0 || p_lives[3:2] == 0;
    assign winner = !match_over ? WIN_NONE :
                    (p_lives == 0) ? WIN_DRAW :
                    (p_lives[1:0] == 0) ? WIN_P2 : WIN_P1;
    // Hitstop holds every game block (physics, bullets, weapons, camera).
    wire live = play_enable && !match_over;
    wire freeze;
    assign running = live && !freeze;
    wire update = tick && running;
    wire [4:0] ev_start;
    wire [7:0] random;
    wire [1:0] vulnerable;

    match_events events (
        .clk(clk), .clear(clear), .tick(tick), .live(live),
        .p_lives(p_lives), .p_percent(p_percent), .freeze(freeze),
        .low_gravity(low_gravity), .blizzard(blizzard), .ev_start(ev_start), .random(random),
        .sudden(sudden), .shake(shake), .banner(banner),
        .ev_hit(sound_events[0]), .ev_heavy(sound_events[1]),
        .ev_ring_out(sound_events[2]), .ev_alert(sound_events[3])
    );

    // ---------------- Polar surprises ---------------------------------
    assign golden_crate = update && ev_start[EV_GOLD];

    wire [11:0] broken;
    crack_ice crack (
        .clk(clk), .clear(clear), .update(update), .start(ev_start[EV_CRACK]),
        .random(random[3:0]), .plat_valid(plat_valid), .plat_drop(plat_drop),
        .broken(broken), .index(crack_index), .state(crack_state)
    );
    // Registered so the broken platform adds nothing to the landing test path.
    logic [11:0] plat_solid;
    always_ff @(posedge clk) plat_solid <= plat_valid & ~broken;

    wire [1:0] orca_hit, orca_push_right;
    orca_event orca (
        .clk(clk), .clear(clear), .update(update), .start(ev_start[EV_ORCA]),
        .from_right(random[4]), .p_x(p_x), .p_y(p_y), .vulnerable(vulnerable),
        .warning(orca_warning), .leaping(orca_leaping), .orca_x(orca_x), .orca_y(orca_y),
        .moving_left(orca_left), .hit(orca_hit), .hit_right(orca_push_right)
    );

    wire [1:0] ring_out, snowball, slot_free, face_next;
    wire [1:0] flap_now, slam_now, slide_live, slide_can_push, slide_connected, floe_pushed;
    wire signed [11:0] floe_x_next;
    wire [23:0] bullet_kb, imp_kb;
    wire [15:0] bullet_lift, bullet_pct, imp_lift, imp_pct;
    wire [11:0] bullet_stun, imp_stun;
    wire [1:0]  bullet_chill, imp_chill;

    // The push each player feels next frame: combat_rules' hit, 1.375 x when the
    // rival has Golden Fish overcharge, or the orca's (kb 380, lift 175, +25 %,
    // 0.34 s in the browser game). One register: combat_rules holds its result
    // for the whole frame, so physics still reads it at the next update.
    logic [23:0] push_kb;
    logic [15:0] push_lift, push_pct;
    logic [11:0] push_stun;
    logic [1:0]  push_chill;
    always_ff @(posedge clk) begin
        for (int t = 0; t < 2; t++) begin : push
            logic signed [11:0] kb;
            kb = $signed(imp_kb[t*12 +: 12]);
            if (overcharge[1 - t]) kb = kb + (kb >>> 2) + (kb >>> 3);
            push_kb[t*12 +: 12] <= orca_hit[t] ? (orca_push_right[t] ? 12'sd203 : -12'sd203) : kb;
            push_lift[t*8 +: 8] <= orca_hit[t] ? 8'd93 : imp_lift[t*8 +: 8];
            push_pct[t*8 +: 8] <= orca_hit[t] ? imp_pct[t*8 +: 8] + 8'd25 : imp_pct[t*8 +: 8];
            push_stun[t*6 +: 6] <= orca_hit[t] ? 6'd20 : imp_stun[t*6 +: 6];
            push_chill[t] <= imp_chill[t] && !orca_hit[t];
        end
    end

    assign respawn = ring_out;
    assign can_pickup = vulnerable;

    for (genvar i = 0; i < 2; i++) begin : player
        localparam logic IS_P2 = (i == 1);
        wire [1:0] class_id = (i == 0) ? class_p1 : class_p2;
        wire [7:0] walk_max, jump_vel, air_jump_vel, max_fall, glide_fall, dash_cooldown;
        wire [3:0] gravity;
        wire [5:0] kb_scale;
        class_table stats (
            .class_id(class_id), .walk_max(walk_max), .jump_vel(jump_vel),
            .air_jump_vel(air_jump_vel), .gravity(gravity), .max_fall(max_fall),
            .glide_fall(glide_fall), .kb_scale(kb_scale), .dash_cooldown(dash_cooldown)
        );

        wire [7:0] recoil;
        weapon_table held_weapon (
            .weapon_id(weapon_id[i*3 +: 3]), .speed(), .lifetime(), .gap(),
            .recoil(recoil), .knockback(), .lift(), .percent(), .stun(),
            .pellets(), .capacity()
        );
        wire [10:0] recoil_scaled = (recoil * kb_scale) >> 4;
        // Low Gravity Aurora: half the pull (the browser game uses 0.52).
        wire [3:0] gravity_now = low_gravity ? gravity >> 1 : gravity;

        player_physics body (
            .clk(clk), .clear(clear), .update(update), .is_p2(IS_P2),
            .held(keys_held[i*6 +: 6]), .pressed(keys_pressed[i*6 +: 6]),
            .class_id(class_id), .walk_max(walk_max), .jump_vel(jump_vel),
            .air_jump_vel(air_jump_vel), .gravity(gravity_now), .max_fall(max_fall),
            .glide_fall(glide_fall), .kb_scale(kb_scale), .dash_cooldown(dash_cooldown),
            .sudden(sudden), .blizzard(blizzard), .plat_valid(plat_solid), .plat_drop(plat_drop),
            .plat_x0(plat_x0), .plat_x1(plat_x1), .plat_y(plat_y),
            .spawn_x($signed(spawn_x[i*12 +: 12])), .spawn_y($signed(spawn_y[i*12 +: 12])),
            .kill_left(kill_left), .kill_right(kill_right), .kill_bottom(kill_bottom),
            .has_floe(has_floe), .floe_x(floe_x), .floe_x_next(floe_x_next),
            .floe_y(floe_y), .floe_w(floe_w), .floe_pushed(floe_pushed[i]),
            .has_wind(has_wind), .wind_x0(wind_x0), .wind_x1(wind_x1),
            .wind_top(wind_top), .wind_bottom(wind_bottom),
            .imp_kb($signed(push_kb[i*12 +: 12])), .imp_lift(push_lift[i*8 +: 8]),
            .imp_pct(push_pct[i*8 +: 8]), .imp_stun(push_stun[i*6 +: 6]),
            .imp_chill(push_chill[i]), .slide_connected(slide_connected[i]),
            .fired(fire[i]), .fire_recoil(recoil_scaled[7:0]), .slot_free(slot_free[i]),
            .px(p_x[i*12 +: 12]), .py(p_y[i*12 +: 12]),
            .face(p_face[i]), .face_next(face_next[i]),
            .lives(p_lives[i*2 +: 2]), .percent(p_percent[i*8 +: 8]),
            .visible(p_visible[i]), .vulnerable(vulnerable[i]),
            .hurt(p_hurt[i]), .chilled(p_chilled[i]),
            .dash_ready(p_dash_ready[i]), .skill_ready(p_skill_ready[i]),
            .anim(p_anim[i*3 +: 3]),
            .want_fire(want_fire[i]), .want_snowball(snowball[i]),
            .flap_now(flap_now[i]), .slam_now(slam_now[i]),
            .slide_live(slide_live[i]), .slide_can_push(slide_can_push[i]),
            .shockwave(p_shockwave[i]), .flap_fx(p_flap[i]),
            .ring_out(ring_out[i])
        );
    end

    projectile_system shots (
        .clk(clk), .clear(clear), .update(update), .p_x(p_x), .p_y(p_y),
        .face_next(face_next), .vulnerable(vulnerable), .ring_out(ring_out),
        .flap_now(flap_now), .fire(fire), .snowball(snowball), .weapon_id(weapon_id),
        .kill_left(kill_left), .kill_right(kill_right),
        .free_slots(free_slots), .slot_free(slot_free),
        .shot_x(shot_x), .shot_y(shot_y), .shot_visible(shot_visible),
        .shot_flash(shot_flash), .shot_right(shot_right), .shot_kind(shot_kind),
        .bullet_kb(bullet_kb), .bullet_lift(bullet_lift), .bullet_pct(bullet_pct),
        .bullet_stun(bullet_stun), .bullet_chill(bullet_chill)
    );

    combat_rules hits (
        .clk(clk), .clear(clear), .update(update), .p_x(p_x), .p_y(p_y),
        .face(p_face), .vulnerable(vulnerable), .ring_out(ring_out),
        .slide_live(slide_live), .slam_now(slam_now), .flap_now(flap_now),
        .bullet_kb(bullet_kb), .bullet_lift(bullet_lift), .bullet_pct(bullet_pct),
        .bullet_stun(bullet_stun), .bullet_chill(bullet_chill),
        .slide_connected(slide_connected),
        .imp_kb(imp_kb), .imp_lift(imp_lift), .imp_pct(imp_pct),
        .imp_stun(imp_stun), .imp_chill(imp_chill)
    );

    floe_ctrl floe (
        .clk(clk), .clear(clear), .update(update), .has_floe(has_floe),
        .start_x(floe_start_x), .min_x(floe_min_x), .max_x(floe_max_x),
        .floe_y(floe_y), .floe_w(floe_w), .p_x(p_x), .p_y(p_y), .face(p_face),
        .can_push(slide_can_push), .floe_x(floe_x), .floe_x_next(floe_x_next),
        .pushed(floe_pushed)
    );
endmodule
