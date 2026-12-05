module arena_game (
    input wire clk, reset, tick, left, right, jump, fire, drop,
    output wire signed [11:0] p1x, p1y, cpu_x, cpu_y,
    output wire p1_right, cpu_right,
    output wire p1_hurt, cpu_hurt, p1_visible, cpu_visible,
    output wire [95:0] shot_x, shot_y,
    output wire [7:0] shot_visible, shot_flash,
    output wire [23:0] shot_kind,
    output wire [2:0] p1_weapon,
    output wire [4:0] p1_ammo,
    output logic crate_visible,
    output logic [9:0] crate_x, crate_y,
    output logic [2:0] crate_type,
    output wire crate_falling,
    output wire [1:0] p1_lives, cpu_lives
);
    // Positions and velocities have four fractional bits.
    localparam logic signed [15:0] GRAVITY = 16'sd6;
    localparam logic signed [15:0] WALK_ACCEL = 16'sd5, WALK_MAX = 16'sd46;
    logic signed [15:0] x [0:1], y [0:1], vx [0:1], vy [0:1];
    logic signed [15:0] next_x [0:1], next_y [0:1], next_vx [0:1], next_vy [0:1];
    logic [1:0] lives [0:1], next_lives [0:1], jumps [0:1], next_jumps [0:1];
    logic face [0:1], next_face [0:1];
    logic [5:0] shield [0:1], next_shield [0:1];
    logic [4:0] hurt [0:1], next_hurt [0:1];
    logic [4:0] cooldown [0:1], next_cooldown [0:1];
    localparam integer SLOTS = 4;
    logic signed [11:0] bx [0:7], by [0:7], next_bx [0:7], next_by [0:7];
    logic signed [3:0] drift [0:7], next_drift [0:7];
    logic active [0:7], next_active [0:7], bullet_right [0:7], next_bullet_right [0:7];
    logic [2:0] shot_type [0:7], next_shot_type [0:7];
    logic [5:0] ttl [0:7], next_ttl [0:7];
    logic [2:0] weapon [0:1], next_weapon [0:1];
    logic [4:0] ammo [0:1], next_ammo [0:1];
    logic [7:0] ai_timer = 0;
    logic signed [15:0] impact_shove [0:1], impact_lift [0:1];
    logic [4:0] impact_stun [0:1];

    logic [9:0] crate_floor;
    logic [2:0] crate_next;
    logic [8:0] crate_wait, crate_age;
    logic pickup [0:1];
    wire [9:0] falling_y = crate_y < crate_floor ? crate_y + 10'd4 : crate_y;
    wire [9:0] supply_y = falling_y < crate_floor ? falling_y : crate_floor;
    assign crate_falling = crate_y < crate_floor;

    typedef struct packed {
        logic signed [11:0] speed;
        logic [5:0] lifetime;
        logic [4:0] gap;
        logic signed [15:0] recoil, shove, lift;
        logic [4:0] stun;
        logic [4:0] capacity;
    } gun_stats;

    function automatic gun_stats gun(input [2:0] id);
        // speed, lifetime, delay, recoil, knockback, lift, stun, ammo
        case (id)
            1: gun = {12'd24, 6'd12, 5'd6,  16'd8, 16'd120, 16'd0,   5'd8, 5'd12}; // Rapid
            2: gun = {12'd11, 6'd44, 5'd28,16'd48, 16'd320, 16'd0,  5'd22, 5'd5}; // Heavy
            3: gun = {12'd36, 6'd24, 5'd23,16'd24, 16'd216, 16'd0,  5'd15, 5'd7}; // Rail
            4: gun = {12'd14, 6'd34, 5'd23,16'd32, 16'd184, 16'd128,5'd17, 5'd6}; // Launcher
            5: gun = {12'd20, 6'd27, 5'd5, 16'd7, 16'd78,  16'd0, 5'd7,  5'd24}; // Machine Gun
            6: gun = {12'd17, 6'd13, 5'd25,16'd62,16'd112, 16'd0, 5'd18, 5'd6}; // Shotgun
            default: gun = {12'd16,6'd44,5'd15,16'd16,16'd160,16'd0, 5'd11, 5'd0}; // Pulse
        endcase
    endfunction

    function automatic signed [15:0] damp(input signed [15:0] velocity);
        logic signed [19:0] scaled;
        begin
            scaled = velocity * 20'sd15;
            damp = (scaled + (scaled < 0 ? 20'sd15 : 20'sd0)) >>> 4;
        end
    endfunction

    assign p1x = x[0] >>> 4;
    assign p1y = y[0] >>> 4;
    assign cpu_x = x[1] >>> 4;
    assign cpu_y = y[1] >>> 4;
    assign p1_right = face[0];
    assign cpu_right = face[1];
    assign p1_hurt = hurt[0] != 0;
    assign cpu_hurt = hurt[1] != 0;
    assign p1_visible = lives[0] != 0 && (shield[0] == 0 || !shield[0][2]);
    assign cpu_visible = lives[1] != 0 && (shield[1] == 0 || !shield[1][2]);
    for (genvar slot = 0; slot < 2*SLOTS; slot = slot + 1) begin : shot_ports
        assign shot_x[slot*12 +: 12] = bx[slot];
        assign shot_y[slot*12 +: 12] = by[slot];
        assign shot_kind[slot*3 +: 3] = shot_type[slot];
        wire gun_stats projectile = gun(shot_type[slot]);
        assign shot_visible[slot] = active[slot];
        assign shot_flash[slot] = active[slot] && ttl[slot] == projectile.lifetime;
    end
    assign {p1_weapon, p1_ammo} = {weapon[0], ammo[0]};
    assign {p1_lives, cpu_lives} = {lives[0], lives[1]};

    // One-way platforms. Return the highest surface crossed by the feet.
    function automatic signed [15:0] land_on(
        input signed [15:0] px, old_y, proposed_y
    );
        begin
            land_on = proposed_y;
            if (px + 16'sd512 > 16'sd3680 && px < 16'sd6560 &&
                old_y <= 16'sd1712 && proposed_y >= 16'sd1712)
                land_on = 16'sd1712; // x 230..410, top 147
            else if (((px + 16'sd512 > 16'sd1120 && px < 16'sd4000) ||
                      (px + 16'sd512 > 16'sd6240 && px < 16'sd9120)) &&
                     old_y <= 16'sd3584 && proposed_y >= 16'sd3584)
                land_on = 16'sd3584; // top 264
            else if (((px + 16'sd512 > 16'sd128 && px < 16'sd3760) ||
                      (px + 16'sd512 > 16'sd6480 && px < 16'sd10112)) &&
                     old_y <= 16'sd5408 && proposed_y >= 16'sd5408)
                land_on = 16'sd5408; // top 378
        end
    endfunction

    always @* begin
        for (integer i = 0; i < 2; i = i + 1) begin : motion
            logic go_left, go_right, want_jump, want_fire, dropping;
            gun_stats current_gun;
            logic [2:0] free_count, pellets_left;
            logic volley;
            logic signed [15:0] proposed_y, landing;
            logic signed [11:0] target_x, target_y;
            go_left = i == 0 ? left : (x[1] > 16'sd8384 ||
                         (x[1] > 16'sd6752 && x[0] < x[1] - 16'sd2240));
            go_right = i == 0 ? right : (x[1] < 16'sd6752 ||
                         (x[1] < 16'sd8384 && x[0] > x[1] + 16'sd1280));
            want_jump = i == 0 ? jump : (jumps[1] == 2 &&
                        (ai_timer[6:0] == 7'd76 || (y[1] > 16'sd5408 && x[1] < 16'sd6480)));
            want_fire = i == 0 ? fire : (y[0] < y[1] + 16'sd320 &&
                        y[0] > y[1] - 16'sd320 && ai_timer[4:0] < 5'd8);
            current_gun = gun(weapon[i]);
            dropping = i == 0 && drop && !want_jump && vy[i] == 0 &&
                       (y[i] == 16'sd1712 || y[i] == 16'sd3584) &&
                       land_on(x[i], y[i], y[i] + 16'sd1) == y[i];
            next_lives[i] = lives[i];
            next_jumps[i] = jumps[i];
            next_x[i] = x[i];
            next_y[i] = y[i];
            next_vx[i] = vx[i];
            next_vy[i] = vy[i];
            next_face[i] = face[i];
            next_hurt[i] = hurt[i] == 0 ? 0 : hurt[i] - 1'b1;
            next_shield[i] = shield[i] == 0 ? 0 : shield[i] - 1'b1;
            next_cooldown[i] = cooldown[i] == 0 ? 0 : cooldown[i] - 1'b1;
            next_weapon[i] = weapon[i];
            next_ammo[i] = ammo[i];
            next_vx[i] = damp(vx[i]);
            if (hurt[i] == 0) begin
                if (go_right != go_left) begin
                    next_vx[i] = next_vx[i] + (go_right ? WALK_ACCEL : -WALK_ACCEL);
                    if (next_vx[i] > WALK_MAX) next_vx[i] = WALK_MAX;
                    if (next_vx[i] < -WALK_MAX) next_vx[i] = -WALK_MAX;
                    next_face[i] = go_right;
                end else begin
                    if (i == 1) next_face[i] = x[0] >= x[1];
                end
            end

            next_vy[i] = vy[i] < 16'sd234 ? vy[i] + GRAVITY : 16'sd240;
            if (want_jump && jumps[i] != 0) begin
                next_vy[i] = jumps[i] == 2 ? -16'sd136 : -16'sd113;
                next_jumps[i] = jumps[i] - 1'b1;
            end
            next_x[i] = x[i] + next_vx[i];
            if (next_x[i] < -16'sd768) next_x[i] = -16'sd768;
            if (next_x[i] > 16'sd10752) next_x[i] = 16'sd10752;
            if (dropping) begin
                next_vy[i] = 16'sd32;
                next_jumps[i] = 1;
            end
            proposed_y = y[i] + next_vy[i];
            landing = dropping ? proposed_y : land_on(next_x[i], y[i], proposed_y);
            next_y[i] = landing;
            if (!dropping && next_vy[i] >= 0 && (landing != proposed_y ||
                land_on(next_x[i], landing, landing + 16'sd1) == landing)) begin
                next_vy[i] = 0;
                next_jumps[i] = 2;
            end

            target_x = x[1-i] >>> 4;
            target_y = y[1-i] >>> 4;
            free_count = 0;
            for (integer slot = i*SLOTS; slot < (i+1)*SLOTS; slot = slot + 1)
                free_count = free_count + {2'b0,!active[slot]};
            pellets_left = weapon[i] == 6 ? 3'd3 : 3'd1;
            volley = want_fire && cooldown[i] == 0 && hurt[i] == 0 && free_count >= pellets_left;
            impact_shove[i] = 0;
            impact_lift[i] = 0;
            impact_stun[i] = 0;
            for (integer slot = i*SLOTS; slot < (i+1)*SLOTS; slot = slot + 1) begin : flight
                gun_stats flying_gun;
                logic hit;
                flying_gun = gun(shot_type[slot]);
                next_active[slot] = active[slot];
                next_shot_type[slot] = shot_type[slot];
                next_ttl[slot] = ttl[slot];
                next_bullet_right[slot] = bullet_right[slot];
                next_bx[slot] = bx[slot];
                next_by[slot] = by[slot];
                next_drift[slot] = drift[slot];
                hit = 0;
                if (active[slot]) begin
                    next_bx[slot] = bx[slot] + (bullet_right[slot] ?
                        $signed(flying_gun.speed) : -$signed(flying_gun.speed));
                    next_by[slot] = by[slot] + drift[slot];
                    next_ttl[slot] = ttl[slot] - 1'b1;
                    hit = shield[1-i] == 0 &&
                        (by[slot] >= target_y || next_by[slot] >= target_y) &&
                        (by[slot] < target_y + 12'sd40 || next_by[slot] < target_y + 12'sd40) &&
                        ((bullet_right[slot] && bx[slot] < target_x + 12'sd32 && next_bx[slot] >= target_x) ||
                         (!bullet_right[slot] && bx[slot] >= target_x && next_bx[slot] < target_x + 12'sd32));
                    if (next_bx[slot] < -12'sd8 || next_bx[slot] > 12'sd648 || ttl[slot] == 1 || hit)
                        next_active[slot] = 0;
                    if (hit) begin
                        impact_shove[i] = impact_shove[i] + (bullet_right[slot] ?
                            $signed(flying_gun.shove) : -$signed(flying_gun.shove));
                        if (flying_gun.stun > impact_stun[i]) impact_stun[i] = flying_gun.stun;
                        if ($signed(flying_gun.lift) > impact_lift[i]) impact_lift[i] = $signed(flying_gun.lift);
                    end
                end else if (volley && pellets_left != 0) begin
                    next_active[slot] = 1;
                    next_shot_type[slot] = weapon[i];
                    next_ttl[slot] = current_gun.lifetime;
                    next_bullet_right[slot] = next_face[i];
                    next_bx[slot] = (x[i] >>> 4) + (next_face[i] ? 16'sd31 : 16'sd0);
                    next_by[slot] = (y[i] >>> 4) + 16'sd19;
                    next_drift[slot] = weapon[i] != 6 || pellets_left == 2 ? 4'sd0 :
                                       pellets_left == 3 ? -4'sd3 : 4'sd3;
                    pellets_left = pellets_left - 1'b1;
                end
            end
            if (volley) begin
                next_cooldown[i] = current_gun.gap;
                next_vx[i] = next_vx[i] + (next_face[i] ?
                    -$signed(current_gun.recoil) : $signed(current_gun.recoil));
                if (ammo[i] != 0) begin
                    next_ammo[i] = ammo[i] - 1'b1;
                    if (ammo[i] == 1) next_weapon[i] = 0;
                end
            end
        end
        for (integer i = 0; i < 2; i = i + 1) begin : impacts
            if (impact_stun[1-i] != 0) begin
                next_vx[i] = next_vx[i] + impact_shove[1-i];
                if (impact_lift[1-i] != 0 && next_vy[i] > -impact_lift[1-i])
                    next_vy[i] = -impact_lift[1-i];
                if (next_vx[i] > 16'sd384) next_vx[i] = 16'sd384;
                if (next_vx[i] < -16'sd384) next_vx[i] = -16'sd384;
                next_hurt[i] = impact_stun[1-i];
            end
        end
        // Resolve both falls after processing both shots.
        for (integer i = 0; i < 2; i = i + 1) begin
            if (next_y[i] >= 16'sd8192) begin
                next_lives[i] = lives[i] - 1'b1;
                next_x[i] = i == 0 ? 16'sd2176 : 16'sd7424;
                next_y[i] = 16'sd3584;
                next_vx[i] = 0;
                next_vy[i] = 0;
                next_jumps[i] = 2;
                next_face[i] = i == 0;
                next_hurt[i] = 0;
                next_shield[i] = 6'd44;
                next_weapon[i] = 0;
                next_ammo[i] = 0;
                next_cooldown[i] = 0;
                for (integer slot = i*SLOTS; slot < (i+1)*SLOTS; slot = slot + 1)
                    next_active[slot] = 0;
            end
        end
    end

    always @* begin
        for (integer i = 0; i < 2; i = i + 1) begin
            logic signed [11:0] fx, fy, cx, cy;
            fx = next_x[i] >>> 4;
            fy = next_y[i] >>> 4;
            cx = $signed({2'b0, crate_x});
            cy = $signed({2'b0, supply_y});
            pickup[i] = crate_visible && (i == 0 || !pickup[0]) && next_lives[i] != 0 && next_shield[i] == 0 &&
                        fx + 12'sd32 > cx && fx < cx + 12'sd20 &&
                        fy + 12'sd40 > cy && fy < cy + 12'sd20;
        end
    end

    wire gun_stats picked_gun = gun(crate_type);

    always @(posedge clk) begin
        if (reset) begin
            crate_visible <= 0;
            crate_x <= 0;
            crate_y <= 0;
            crate_floor <= 0;
            crate_type <= 5;
            crate_next <= 0;
            crate_wait <= 75;
            crate_age <= 0;
        end else if (tick && lives[0] != 0 && lives[1] != 0) begin
            if (crate_visible) begin
                crate_y <= supply_y;
                if (pickup[0] || pickup[1] || crate_age == 419) begin
                    crate_visible <= 0;
                    crate_wait <= 150;
                end else crate_age <= crate_age + 1'b1;
            end else if (crate_wait != 0) begin
                crate_wait <= crate_wait - 1'b1;
            end else begin
                crate_visible <= 1;
                crate_y <= 41;
                crate_age <= 0;
                crate_next <= crate_next == 5 ? 3'd0 : crate_next + 1'b1;
                case (crate_next)
                    0: begin crate_type <= 5; crate_x <= 198; crate_floor <= 244; end
                    1: begin crate_type <= 6; crate_x <= 305; crate_floor <= 127; end
                    2: begin crate_type <= 1; crate_x <= 196; crate_floor <= 244; end
                    3: begin crate_type <= 2; crate_x <= 315; crate_floor <= 127; end
                    4: begin crate_type <= 3; crate_x <= 468; crate_floor <= 244; end
                    default: begin crate_type <= 4; crate_x <= 132; crate_floor <= 244; end
                endcase
            end
        end
    end

    always @(posedge clk) begin
        if (reset) begin
            ai_timer <= 0;
            for (integer slot = 0; slot < 2*SLOTS; slot = slot + 1) begin
                bx[slot] <= 0;
                by[slot] <= 0;
                drift[slot] <= 0;
                active[slot] <= 0;
                bullet_right[slot] <= 0;
                shot_type[slot] <= 0;
                ttl[slot] <= 0;
            end
            for (integer i = 0; i < 2; i = i + 1) begin
                x[i] <= i == 0 ? 16'sd2176 : 16'sd7424;
                y[i] <= 16'sd3584;
                vx[i] <= 0;
                vy[i] <= 0;
                lives[i] <= 3;
                jumps[i] <= 2;
                face[i] <= i == 0;
                shield[i] <= 0;
                hurt[i] <= 0;
                cooldown[i] <= 0;
                weapon[i] <= 0;
                ammo[i] <= 0;
            end
        end else if (tick && lives[0] != 0 && lives[1] != 0) begin
            ai_timer <= ai_timer + 1'b1;
            for (integer slot = 0; slot < 2*SLOTS; slot = slot + 1) begin
                bx[slot] <= next_bx[slot];
                by[slot] <= next_by[slot];
                drift[slot] <= next_drift[slot];
                active[slot] <= next_active[slot];
                bullet_right[slot] <= next_bullet_right[slot];
                shot_type[slot] <= next_shot_type[slot];
                ttl[slot] <= next_ttl[slot];
            end
            for (integer i = 0; i < 2; i = i + 1) begin
                x[i] <= next_x[i];
                y[i] <= next_y[i];
                vx[i] <= next_vx[i];
                vy[i] <= next_vy[i];
                lives[i] <= next_lives[i];
                jumps[i] <= next_jumps[i];
                face[i] <= next_face[i];
                shield[i] <= next_shield[i];
                hurt[i] <= next_hurt[i];
                cooldown[i] <= next_cooldown[i];
                weapon[i] <= pickup[i] ? crate_type : next_weapon[i];
                ammo[i] <= pickup[i] ? picked_gun.capacity : next_ammo[i];
            end
        end
    end
endmodule
