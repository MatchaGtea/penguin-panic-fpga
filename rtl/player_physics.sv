// One penguin: movement, jumps, dash, belly slide, slam, glide, knockback %,
// lives. Owner: lead. arena_game instantiates two of these.
//
// Positions and velocities are fixed point with 4 fractional bits
// (1 pixel = 16). x, y are the TOP-LEFT corner of the 32 x 40 penguin.
// State changes only when `update` is high (once per frame).
module player_physics (
    input  wire         clk,
    input  wire         clear,          // new match / reset
    input  wire         update,         // frame tick while playing
    input  wire         is_p2,
    input  wire [5:0]   held, pressed,  // see key_decoder
    // class_table
    input  wire [1:0]   class_id,
    input  wire [7:0]   walk_max, jump_vel, air_jump_vel,
    input  wire [3:0]   gravity,
    input  wire [7:0]   max_fall, glide_fall,
    input  wire [5:0]   kb_scale,       // 16 = normal weight, smaller = heavier
    input  wire [7:0]   dash_cooldown,
    input  wire         sudden,         // both on the last life: KB at least 100 %
    input  wire [1:0]   blizzard,       // {to the left, blowing}: Blizzard surprise
    // arena_maps
    input  wire [11:0]  plat_valid, plat_drop,
    input  wire [143:0] plat_x0, plat_x1, plat_y,
    input  wire signed [11:0] spawn_x, spawn_y,
    input  wire signed [11:0] kill_left, kill_right, kill_bottom,
    input  wire         has_floe,
    input  wire signed [11:0] floe_x, floe_x_next, floe_y, floe_w,
    input  wire         floe_pushed,
    input  wire         has_wind,
    input  wire signed [11:0] wind_x0, wind_x1, wind_top, wind_bottom,
    // combat_rules (registered hit from the previous frame)
    input  wire signed [11:0] imp_kb,
    input  wire [7:0]   imp_lift, imp_pct,
    input  wire [5:0]   imp_stun,
    input  wire         imp_chill,
    input  wire         slide_connected,
    // weapons
    input  wire         fired,
    input  wire [7:0]   fire_recoil,
    input  wire         slot_free,
    // state
    output wire signed [11:0] px, py,
    output logic        face,           // 1 = facing right
    output wire         face_next,
    output logic [1:0]  lives,
    output logic [7:0]  percent,
    output wire         visible, vulnerable, hurt, chilled,
    output wire         dash_ready, skill_ready,
    output logic [2:0]  anim,
    // requests and events
    output wire         want_fire, want_snowball,
    output wire         flap_now,       // High Jumper gale flap this frame
    output wire         slam_now,       // Heavy slam landed
    output wire         slide_live,     // sliding and not yet hit anyone
    output wire         slide_can_push, // may push the floe
    output wire         shockwave, flap_fx,   // effects for the renderer
    output wire         ring_out        // fell out during this update
);
    import penguin_pkg::*;

    // Browser game values converted to 1/16 pixel per frame.
    localparam logic signed [15:0] VX_LIMIT = 16'sd384;
    localparam logic signed [15:0] SLIDE_SPEED = 16'sd157, DASH_SPEED = 16'sd136;
    localparam logic signed [15:0] SLAM_SPEED = 16'sd181, WIND_MAX_RISE = -16'sd98;
    localparam logic [4:0] SLIDE_FRAMES = 5'd16;
    localparam logic [3:0] DASH_FRAMES = 4'd8, DROP_FRAMES = 4'd8, FX_FRAMES = 4'd12;
    localparam logic [2:0] COYOTE_FRAMES = 3'd5;
    localparam logic [7:0] SHIELD_FRAMES = 8'd120, SKILL_FRAMES = 8'd192;
    localparam logic [6:0] CHILL_FRAMES = 7'd108;

    logic signed [15:0] x, y, vx, vy;
    logic grounded, riding, air_jump, slam, floe_blocked, slide_hit_done;
    logic [2:0] coyote;
    logic [3:0] drop_t, dash_t, shock_t, flap_t;
    logic [4:0] slide_t;
    logic [7:0] dash_cd, skill_cd, shield;
    logic [5:0] hurt_t;
    logic [6:0] chill_t;

    assign px = x >>> 4;
    assign py = y >>> 4;

    // ---------------- Buttons and which action starts ------------------
    wire alive   = lives != 2'd0;
    wire left    = held[K_LEFT], right = held[K_RIGHT];
    wire up_held = held[K_UP], up_pressed = pressed[K_UP];
    wire down    = held[K_DOWN] || pressed[K_DOWN];
    wire shoot   = held[K_SHOOT] || pressed[K_SHOOT];
    wire dash_pressed = pressed[K_DASH];
    wire busy    = dash_t != 0 || slide_t != 0 || slam;

    wire dash_ok     = alive && dash_pressed && dash_cd == 0;
    wire start_slide = dash_ok && down && grounded && !busy;
    wire start_slam  = dash_ok && down && !grounded && class_id == CLS_HEAVY &&
                       dash_t == 0 && !slam;
    wire start_dash  = dash_ok && !start_slide && !start_slam && !busy;

    assign want_snowball = alive && class_id == CLS_AGILE && down && pressed[K_SHOOT] &&
                           skill_cd == 0 && slot_free && !busy && !start_slide && !start_dash;
    assign want_fire = alive && shoot && !busy && !start_slide && !start_dash &&
                       !start_slam && !want_snowball;

    wire ground_jump = grounded || coyote != 0;
    wire do_jump = alive && up_pressed && !start_dash && !start_slide && !start_slam &&
                   dash_t == 0 && !slam && (ground_jump || air_jump);
    wire do_flap = do_jump && !ground_jump && class_id == CLS_HIGH_JUMPER;

    wire move_right = right && !left, move_left = left && !right;
    assign face_next = busy ? face : move_right ? 1'b1 : move_left ? 1'b0 : face;

    // ---------------- Drop through a one-way platform -------------------
    logic drop_here, solid_here;
    always_comb begin
        drop_here = 1'b0;
        solid_here = 1'b0;
        for (int p = 0; p < MAX_PLATFORMS; p++) begin
            if (plat_valid[p] &&
                x + 16'sd416 >= $signed({plat_x0[p*12 +: 12], 4'b0}) &&
                x + 16'sd96  <= $signed({plat_x1[p*12 +: 12], 4'b0}) &&
                y + 16'sd640 == $signed({plat_y[p*12 +: 12], 4'b0})) begin
                if (plat_drop[p]) drop_here = 1'b1;
                else              solid_here = 1'b1;
            end
        end
    end
    wire do_drop = alive && pressed[K_DOWN] && !dash_pressed && grounded && !busy &&
                   drop_here && !solid_here;

    // ---------------- Knockback from the last frame's hit ---------------
    // push = base * (1 + percent/128) * weight; 25 % extra while airborne.
    wire got_hit = imp_stun != 0 && shield == 0;
    wire [8:0] percent_sum = {1'b0, percent} + {1'b0, imp_pct};
    wire [7:0] percent_hit = percent_sum > 9'(PERCENT_MAX) ? 8'(PERCENT_MAX) : percent_sum[7:0];
    wire signed [9:0]  kb_percent = $signed({2'b0, percent_hit}) + 10'sd128;
    wire signed [21:0] kb_scaled = (imp_kb * kb_percent) >>> 7;
    wire signed [28:0] kb_weighted = (kb_scaled * $signed({1'b0, kb_scale})) >>> 4;
    wire signed [28:0] kb_final = grounded ? kb_weighted : kb_weighted + (kb_weighted >>> 2);
    wire signed [15:0] push_x = kb_final >  29'sd768 ?  16'sd768 :
                                kb_final < -29'sd768 ? -16'sd768 : kb_final[15:0];
    wire [17:0] lift_scaled = (imp_lift * (10'd256 + {2'b0, percent_hit})) >> 8;
    wire signed [15:0] push_up = lift_scaled > 18'd240 ? 16'sd240 : $signed(lift_scaled[15:0]);

    // ---------------- Next velocity and position ------------------------
    logic signed [15:0] nvx, nvy, nx, ny;
    logic signed [15:0] limit, accel, drag, fall_cap, best_y, floe_surf;
    logic signed [15:0] surf [0:MAX_PLATFORMS-1];
    logic [MAX_PLATFORMS-1:0] touch;
    logic landed, on_floe, dir_right, approaching_floe, floe_touch, win;
    logic signed [11:0] centre_x, centre_y;

    always_comb begin
        nvx = vx;
        nvy = vy;
        dir_right = move_right ? 1'b1 : move_left ? 1'b0 : face;
        centre_x = px + 12'sd16;
        centre_y = py + 12'sd20;
        limit = chilled ? $signed({8'b0, walk_max >> 1}) + $signed({8'b0, walk_max >> 3})
                        : $signed({8'b0, walk_max});
        accel = hurt ? 16'sd3 : grounded ? 16'sd10 : 16'sd6;
        drag  = !grounded ? 16'sd1 : hurt ? 16'sd2 : 16'sd8;
        fall_cap = (class_id == CLS_HIGH_JUMPER && up_held && !grounded && vy > 0)
                   ? $signed({8'b0, glide_fall}) : $signed({8'b0, max_fall});

        if (start_slide || (slide_t != 0 && !do_jump)) begin
            // Belly slide: fixed speed; at the end fall back to 7/8 walk speed.
            nvx = (start_slide ? dir_right : face) ? SLIDE_SPEED : -SLIDE_SPEED;
            if (!start_slide && slide_t == 5'd1)
                nvx = face ? limit - (limit >>> 3) : (limit >>> 3) - limit;
            nvy = grounded ? 16'sd0 : vy + $signed({12'b0, gravity});
            if (nvy > $signed({8'b0, max_fall})) nvy = $signed({8'b0, max_fall});
        end else if (slam || start_slam) begin
            nvy = SLAM_SPEED;
            nvx = start_slam ? vx >>> 2 : vx - (vx >>> 4);
        end else if (start_dash || dash_t != 0) begin
            nvx = (start_dash ? dir_right : face) ? DASH_SPEED : -DASH_SPEED;
            if (!start_dash && dash_t == 4'd1)
                nvx = face ? limit - (limit >>> 3) : (limit >>> 3) - limit;
            nvy = 16'sd0;
        end else begin
            if (move_right) begin
                if (vx < limit) nvx = (vx + accel > limit) ? limit : vx + accel;
                else            nvx = (vx - drag < limit) ? limit : vx - drag;
            end else if (move_left) begin
                if (vx > -limit) nvx = (vx - accel < -limit) ? -limit : vx - accel;
                else             nvx = (vx + drag > -limit) ? -limit : vx + drag;
            end else begin
                if (vx > 0)      nvx = (vx > drag) ? vx - drag : 16'sd0;
                else             nvx = (vx < -drag) ? vx + drag : 16'sd0;
            end
            // Extra air drag so a launched penguin arcs down.
            if (!grounded && (vx > limit + (limit >>> 2) || vx < -limit - (limit >>> 2)))
                nvx = nvx - (nvx >>> 5);

            if (do_jump)
                nvy = -$signed({8'b0, ground_jump ? jump_vel : air_jump_vel});
            nvy = nvy + $signed({12'b0, gravity});
            if (nvy > fall_cap) nvy = fall_cap;
        end

        // Ice Cavern updraft.
        if (has_wind && !grounded && !slam && centre_x >= wind_x0 && centre_x <= wind_x1 &&
            centre_y >= wind_top && centre_y <= wind_bottom && nvy > WIND_MAX_RISE)
            nvy = nvy - 16'sd6;

        // Bounce back after pushing the floe.
        if (floe_pushed) begin
            nvx = face ? -16'sd36 : 16'sd36;
            if (!grounded && nvy > -16'sd46) nvy = -16'sd46;
        end
        if (do_drop && nvy < 16'sd20) nvy = 16'sd20;

        nx = x + nvx;
        // Blizzard: a steady sideways drift, weaker on the ground (browser x0.65).
        if (blizzard[0])
            nx = nx + (blizzard[1] ? (grounded ? -16'sd5 : -16'sd8) : (grounded ? 16'sd5 : 16'sd8));
        if (riding && grounded)             // carried by the floe
            nx = nx + $signed({floe_x_next - floe_x, 4'b0});
        if (floe_pushed) begin
            if (face && nx > $signed({floe_x - 12'sd31, 4'b0}))
                nx = $signed({floe_x - 12'sd31, 4'b0});
            if (!face && nx < $signed({floe_x + floe_w - 12'sd1, 4'b0}))
                nx = $signed({floe_x + floe_w - 12'sd1, 4'b0});
        end
        ny = y + nvy;

        // Landing: pick the highest surface the feet crossed from above.
        // All surfaces are tested at once (a chain of 12 tests was too slow
        // for one clock). A touched surface wins when no other touched
        // surface is higher; on a tie the floe wins.
        approaching_floe = slide_t != 0 && !floe_blocked &&
                           (centre_x < floe_x || centre_x > floe_x + floe_w);
        for (int p = 0; p < MAX_PLATFORMS; p++) begin
            surf[p] = $signed({plat_y[p*12 +: 12], 4'b0}) - 16'sd640;
            touch[p] = nvy >= 0 && plat_valid[p] && !(plat_drop[p] && (drop_t != 0 || do_drop)) &&
                       nx + 16'sd416 >= $signed({plat_x0[p*12 +: 12], 4'b0}) &&
                       nx + 16'sd96  <= $signed({plat_x1[p*12 +: 12], 4'b0}) &&
                       y <= surf[p] && surf[p] <= ny;
        end
        floe_surf = $signed({floe_y, 4'b0}) - 16'sd640;
        floe_touch = nvy >= 0 && has_floe && !approaching_floe && !floe_pushed &&
                     nx + 16'sd416 >= $signed({floe_x_next, 4'b0}) &&
                     nx + 16'sd96  <= $signed({floe_x_next + floe_w, 4'b0}) &&
                     y <= floe_surf && floe_surf <= ny;
        best_y = 16'sd0;
        on_floe = floe_touch;
        for (int p = 0; p < MAX_PLATFORMS; p++) begin
            win = touch[p];
            for (int q = 0; q < MAX_PLATFORMS; q++)
                if (touch[q] && surf[q] < surf[p]) win = 1'b0;
            if (win) best_y = best_y | surf[p];     // all winners have the same height
            if (touch[p] && surf[p] < floe_surf) on_floe = 1'b0;
        end
        if (on_floe) best_y = floe_surf;
        landed = floe_touch || touch != 0;
        if (landed) begin
            ny = best_y;
            nvy = 16'sd0;
        end
    end

    // Ring-out is decided on the current (registered) position, so the bullet,
    // hit and weapon logic does not wait for the landing test. The penguin
    // respawns one frame later, while it is already off the screen.
    assign ring_out = update && alive &&
                      (px < kill_left || px > kill_right || py >= kill_bottom);

    // Velocity changes that must not move the penguin until the next frame.
    logic signed [15:0] cvx, cvy;
    always_comb begin
        cvx = nvx;
        cvy = nvy;
        if (fired)
            cvx = cvx - (face_next ? $signed({8'b0, fire_recoil}) : -$signed({8'b0, fire_recoil}));
        if (got_hit) begin
            cvx = cvx + push_x;
            if (push_up != 0 && cvy > -push_up) cvy = -push_up;
        end
        if (cvx > VX_LIMIT)  cvx = VX_LIMIT;
        if (cvx < -VX_LIMIT) cvx = -VX_LIMIT;
    end

    always_ff @(posedge clk) begin
        if (clear || (update && ring_out)) begin
            // (Re)spawn. A new match gives 3 lives; a ring-out costs one.
            x <= $signed({spawn_x, 4'b0});
            y <= $signed({spawn_y, 4'b0});
            vx <= '0;
            vy <= '0;
            face <= !is_p2;
            lives <= clear ? 2'(LIVES_START) : lives - 2'd1;
            percent <= '0;
            grounded <= clear;              // stand (not fall) during the countdown
            riding <= 1'b0;
            air_jump <= 1'b1;
            coyote <= '0;
            slam <= 1'b0;
            floe_blocked <= 1'b0;
            slide_hit_done <= 1'b0;
            drop_t <= '0;
            dash_t <= '0;
            slide_t <= '0;
            shock_t <= '0;
            flap_t <= '0;
            dash_cd <= '0;
            skill_cd <= '0;
            hurt_t <= '0;
            chill_t <= '0;
            shield <= clear ? 8'd0 : SHIELD_FRAMES;
        end else if (update && alive) begin
            x <= nx;
            y <= ny;
            vx <= cvx;
            vy <= cvy;
            face <= face_next;
            grounded <= landed && !(got_hit && push_up >= 16'sd29);
            riding <= on_floe && !got_hit;
            coyote <= landed ? COYOTE_FRAMES : do_jump ? 3'd0 :
                      coyote != 0 ? coyote - 3'd1 : 3'd0;
            if (landed)                      air_jump <= 1'b1;
            else if (do_jump && !ground_jump) air_jump <= 1'b0;

            drop_t <= do_drop ? DROP_FRAMES : drop_t != 0 ? drop_t - 4'd1 : 4'd0;
            dash_t <= start_dash ? DASH_FRAMES : dash_t != 0 ? dash_t - 4'd1 : 4'd0;
            if (got_hit || floe_pushed || do_jump) slide_t <= '0;
            else if (start_slide)                  slide_t <= SLIDE_FRAMES;
            else if (slide_t != 0)                 slide_t <= slide_t - 5'd1;
            if (got_hit)                slam <= 1'b0;
            else if (start_slam)        slam <= 1'b1;
            else if (slam && landed)    slam <= 1'b0;

            if (start_slide) begin
                slide_hit_done <= 1'b0;
                floe_blocked <= riding;     // cannot push the floe you stand on
            end else begin
                if (slide_connected) slide_hit_done <= 1'b1;
                if (floe_pushed)     floe_blocked <= 1'b1;
            end

            dash_cd <= (start_dash || start_slide || start_slam) ? dash_cooldown :
                       dash_cd != 0 ? dash_cd - 8'd1 : 8'd0;
            skill_cd <= want_snowball ? SKILL_FRAMES :
                        skill_cd != 0 ? skill_cd - 8'd1 : 8'd0;
            shield <= shield != 0 ? shield - 8'd1 : 8'd0;

            shock_t <= (slam && landed) ? FX_FRAMES : shock_t != 0 ? shock_t - 4'd1 : 4'd0;
            flap_t  <= do_flap ? FX_FRAMES : flap_t != 0 ? flap_t - 4'd1 : 4'd0;

            if (got_hit) begin
                percent <= percent_hit;
                hurt_t <= imp_stun;
            end else if (start_dash || start_slide || start_slam) begin
                hurt_t <= '0;               // dashing cancels hit-stun
            end else if (hurt_t != 0) begin
                hurt_t <= hurt_t - 6'd1;
            end
            // Sudden death: raise the percent register only (not the motion path).
            if (sudden && !got_hit && percent < 8'd100) percent <= 8'd100;
            chill_t <= (got_hit && imp_chill) ? CHILL_FRAMES :
                       chill_t != 0 ? chill_t - 7'd1 : 7'd0;
        end
    end

    // ---------------- Outputs -------------------------------------------
    assign hurt = hurt_t != 0;
    assign chilled = chill_t != 0;
    assign visible = alive && (shield == 0 || !shield[2]);   // blink while safe
    assign vulnerable = alive && shield == 0;
    assign dash_ready = dash_cd == 0;
    assign skill_ready = skill_cd == 0;
    assign flap_now = flap_t == FX_FRAMES;
    assign slam_now = shock_t == FX_FRAMES;
    assign shockwave = shock_t != 0;
    assign flap_fx = flap_t != 0;
    assign slide_live = slide_t != 0 && !slide_hit_done;
    assign slide_can_push = slide_t != 0 && !floe_blocked;

    always_comb begin
        if (slam)              anim = ANIM_SLAM;
        else if (slide_t != 0) anim = ANIM_SLIDE;
        else if (dash_t != 0)  anim = ANIM_DASH;
        else if (!grounded)
            anim = (class_id == CLS_HIGH_JUMPER && up_held && vy > 0) ? ANIM_GLIDE :
                   vy < 0 ? ANIM_JUMP : ANIM_FALL;
        else if (vx > 16'sd8 || vx < -16'sd8) anim = ANIM_RUN;
        else                   anim = ANIM_IDLE;
    end
endmodule
