// Draws the arena and its moving objects with a two-clock pixel pipeline.
// OWNER: Akarawit. Sprite, gun, and crate pixels come from shared ROMs.
module arena_video (
    input  wire         clk,
    input  wire         tick,
    input  wire [9:0]   h, v,
    input  wire [1:0]   map_id,
    input  wire [1:0]   class_p1, class_p2,
    input  wire signed [11:0] camera_x, camera_y,
    input  wire [8:0]   camera_span,
    input  wire [11:0]  plat_valid,
    input  wire [143:0] plat_x0, plat_x1, plat_y,
    input  wire         has_floe,
    input  wire signed [11:0] floe_x, floe_y, floe_w,
    input  wire         has_wind,
    input  wire signed [11:0] wind_x0, wind_x1, wind_top, wind_bottom,
    input  wire [23:0]  p_x, p_y,
    input  wire [1:0]   p_face, p_visible, p_hurt, p_chilled, p_shockwave, p_flap,
    input  wire [5:0]   p_anim,
    input  wire [95:0]  shot_x, shot_y,
    input  wire [7:0]   shot_visible, shot_flash, shot_right,
    input  wire [23:0]  shot_kind,
    input  wire [5:0]   weapon_id,
    input  wire         crate_visible, crate_falling,
    input  wire [9:0]   crate_x, crate_y,
    input  wire [2:0]   crate_type,
    // Polar surprises (added by lead)
    input  wire         crate_golden,           // Golden Fish crate
    input  wire [1:0]   overcharge,             // gold bullets for this player
    input  wire [3:0]   crack_index,            // Cracking Ice platform
    input  wire [1:0]   crack_state,            // 0 solid, 1 cracking, 2 broken
    input  wire         orca_warning, orca_leaping, orca_left,
    input  wire signed [11:0] orca_x, orca_y,   // orca centre, world px
    output logic [11:0] rgb
);
    import penguin_pkg::*;

    // Ice Cavern's outer platforms and side walls should stay in view even
    // when both players move close together. Fit the cavern plus a margin
    // using the same transform for the picture, collision overlay and actors.
    wire frame_cavern = map_id == MAP_ICE_CAVERN;
    wire [8:0] view_span = frame_cavern && camera_span < 9'd352 ? 9'd352 : camera_span;
    wire signed [11:0] span = $signed({3'b000, view_span});
    wire signed [11:0] half_width = span + (span >>> 2);
    wire signed [11:0] half_height = span - (span >>> 4);

    function automatic signed [11:0] clamp_center(
        input logic signed [11:0] center, lower, upper
    );
        clamp_center = center < lower ? lower : center > upper ? upper : center;
    endfunction

    // Bounds are world pixels. The far edges allow for the final VGA pixel
    // being at (639, 479) and for fixed-point rounding.
    wire signed [11:0] view_x = frame_cavern ?
        clamp_center(camera_x, 12'sd1082 - half_width, 12'sd240 + half_width) : camera_x;
    wire signed [11:0] view_y = frame_cavern ?
        clamp_center(camera_y, 12'sd611 - half_height, 12'sd104 + half_height) : camera_y;

    // ---- clock 1: screen pixel -> world pixel, read background --------
    wire signed [11:0] offset_x = $signed({2'b00, h}) - 12'sd320;
    wire signed [11:0] offset_y = $signed({2'b00, v}) - 12'sd240;
    wire signed [21:0] scaled_x = offset_x * $signed({1'b0, view_span});
    wire signed [21:0] scaled_y = offset_y * $signed({1'b0, view_span});
    wire signed [11:0] world_x = view_x + 12'(scaled_x >>> 8);
    wire signed [11:0] world_y = view_y + 12'(scaled_y >>> 8);
    // The browser stage picture (660 x 350) covers world (0,0)-(1319,699).
    // ROM at half size: 330 x 175.
    wire [8:0] scene_x = world_x < 0 ? 9'd0 : world_x >= 1320 ? 9'd329 : world_x[10:2];
    wire [7:0] scene_y = world_y < 0 ? 8'd0 : world_y >= 700 ? 8'd174 : world_y[9:2];

    wire [11:0] background;
    arena_art art (.clk(clk), .map_id(map_id), .scene_x(scene_x), .scene_y(scene_y), .color(background));

    // Keep animation state per player. The counter advances only on game
    // ticks, so VGA scan timing cannot change the animation speed.
    logic [2:0] anim_frame [0:1];
    logic [3:0] anim_ticks [0:1];
    logic [2:0] old_anim [0:1];
    logic old_hurt [0:1];
    logic [1:0] prop_frame = 2'd0;
    logic [2:0] prop_ticks = 3'd0;
    integer init_i;
    initial begin
        for (init_i = 0; init_i < 2; init_i = init_i + 1) begin
            anim_frame[init_i] = 3'd0;
            anim_ticks[init_i] = 4'd0;
            old_anim[init_i] = ANIM_IDLE;
            old_hurt[init_i] = 1'b0;
        end
    end
    integer ai;
    always_ff @(posedge clk) begin
        if (tick) begin
            if (crate_falling) begin
                if (prop_ticks == 3'd7) begin
                    prop_ticks <= 3'd0;
                    prop_frame <= prop_frame + 2'd1;
                end else prop_ticks <= prop_ticks + 3'd1;
            end else begin
                prop_ticks <= 3'd0;
                prop_frame <= 2'd0;
            end
            for (ai = 0; ai < 2; ai = ai + 1) begin
                if (p_anim[ai*3 +: 3] != old_anim[ai] || p_hurt[ai] != old_hurt[ai]) begin
                    old_anim[ai] <= p_anim[ai*3 +: 3];
                    old_hurt[ai] <= p_hurt[ai];
                    anim_frame[ai] <= 3'd0;
                    anim_ticks[ai] <= 4'd0;
                end else begin
                    if (anim_ticks[ai] + 4'd1 >= frame_period(ai)) begin
                        anim_ticks[ai] <= 4'd0;
                        if (anim_frame[ai] + 3'd1 >= frame_count(ai)) anim_frame[ai] <= 3'd0;
                        else anim_frame[ai] <= anim_frame[ai] + 3'd1;
                    end else anim_ticks[ai] <= anim_ticks[ai] + 4'd1;
                end
            end
        end
    end

    function automatic [2:0] frame_count(input integer player);
        logic [2:0] anim;
        begin
            anim = p_anim[player*3 +: 3];
            if (p_hurt[player]) frame_count = 3'd3;
            else case (anim)
                ANIM_IDLE: frame_count = 3'd4;
                ANIM_RUN:  frame_count = 3'd6;
                ANIM_JUMP: frame_count = 3'd2;
                ANIM_FALL, ANIM_SLAM: frame_count = 3'd2;
                ANIM_SLIDE, ANIM_DASH: frame_count = 3'd3;
                ANIM_GLIDE: frame_count = 3'd4;
                default: frame_count = 3'd4;
            endcase
        end
    endfunction

    function automatic [3:0] frame_period(input integer player);
        logic [2:0] anim;
        begin
            anim = p_anim[player*3 +: 3];
            if (p_hurt[player]) frame_period = 4'd6;
            else case (anim)
                ANIM_IDLE: frame_period = 4'd10;
                ANIM_RUN:  frame_period = 4'd5;
                ANIM_JUMP: frame_period = 4'd8;
                ANIM_FALL, ANIM_SLAM: frame_period = 4'd9;
                ANIM_SLIDE, ANIM_DASH: frame_period = 4'd4;
                ANIM_GLIDE: frame_period = 4'd5;
                default: frame_period = 4'd10;
            endcase
        end
    endfunction

    // Clock-one sprite and gun addresses. Coordinates are relative to the
    // feet anchor; guards are registered separately because the ROMs wrap.
    logic [1:0] sprite_class_a, sprite_class_b;
    logic [2:0] sprite_pose_a, sprite_pose_b, sprite_frame_a, sprite_frame_b;
    logic [4:0] sprite_u_a, sprite_v_a, sprite_u_b, sprite_v_b;
    logic sprite_in_a, sprite_in_b;
    logic [2:0] gun_weapon_a, gun_weapon_b;
    logic [4:0] gun_u_a, gun_u_b;
    logic [3:0] gun_v_a, gun_v_b;
    logic gun_in_a, gun_in_b;

    logic signed [12:0] k_a, k_b, m_a, m_b;
    logic signed [12:0] sx_a, sx_b, sy_a, sy_b;
    logic signed [12:0] hand_a, hand_b, grip_x_a, grip_x_b, grip_y_a, grip_y_b;
    logic signed [12:0] su_a, su_b, sv_a, sv_b, gu_a, gu_b, gv_a, gv_b;
    logic [2:0] pose_a, pose_b;
    logic chilled_strip_a, chilled_strip_b;
    always_comb begin
        sx_a = $signed({p_x[11], p_x[11:0]}) + 13'sd16;
        sx_b = $signed({p_x[23], p_x[23:12]}) + 13'sd16;
        sy_a = $signed({p_y[11], p_y[11:0]}) + 13'sd40;
        sy_b = $signed({p_y[23], p_y[23:12]}) + 13'sd40;
        k_a = ($signed(world_x) - sx_a) >>> 1;
        k_b = ($signed(world_x) - sx_b) >>> 1;
        m_a = ($signed(world_y) - sy_a) >>> 1;
        m_b = ($signed(world_y) - sy_b) >>> 1;
        su_a = p_face[0] ? k_a + 13'sd15 : 13'sd14 - k_a;
        su_b = p_face[1] ? k_b + 13'sd15 : 13'sd14 - k_b;
        sv_a = m_a + 13'sd29;
        sv_b = m_b + 13'sd29;
        sprite_in_a = p_visible[0] && su_a >= 0 && su_a <= 31 && sv_a >= 0 && sv_a <= 31;
        sprite_in_b = p_visible[1] && su_b >= 0 && su_b <= 31 && sv_b >= 0 && sv_b <= 31;
        chilled_strip_a = k_a >= -13'sd8 && k_a < 13'sd8;
        chilled_strip_b = k_b >= -13'sd8 && k_b < 13'sd8;
        sprite_u_a = su_a[4:0]; sprite_v_a = sv_a[4:0];
        sprite_u_b = su_b[4:0]; sprite_v_b = sv_b[4:0];
        sprite_class_a = class_p1; sprite_class_b = class_p2;
        if (p_hurt[0]) pose_a = 3'd7;
        else case (p_anim[2:0])
            ANIM_GLIDE: pose_a = 3'd6;
            ANIM_SLAM: pose_a = 3'd3;
            default: pose_a = p_anim[2:0];
        endcase
        if (p_hurt[1]) pose_b = 3'd7;
        else case (p_anim[5:3])
            ANIM_GLIDE: pose_b = 3'd6;
            ANIM_SLAM: pose_b = 3'd3;
            default: pose_b = p_anim[5:3];
        endcase
        sprite_pose_a = pose_a; sprite_pose_b = pose_b;
        sprite_frame_a = anim_frame[0];
        sprite_frame_b = anim_frame[1];

        hand_a = class_p1 == CLS_HEAVY ? 13'sd5 : 13'sd4;
        hand_b = class_p2 == CLS_HEAVY ? 13'sd5 : 13'sd4;
        case (weapon_id[2:0])
            W_HEAVY: begin grip_x_a=13'sd5; grip_y_a=13'sd8; end
            W_SHOTGUN: begin grip_x_a=13'sd5; grip_y_a=13'sd7; end
            W_LAUNCHER: begin grip_x_a=13'sd7; grip_y_a=13'sd8; end
            default: begin grip_x_a=13'sd6; grip_y_a=13'sd8; end
        endcase
        case (weapon_id[5:3])
            W_HEAVY: begin grip_x_b=13'sd5; grip_y_b=13'sd8; end
            W_SHOTGUN: begin grip_x_b=13'sd5; grip_y_b=13'sd7; end
            W_LAUNCHER: begin grip_x_b=13'sd7; grip_y_b=13'sd8; end
            default: begin grip_x_b=13'sd6; grip_y_b=13'sd8; end
        endcase
        gu_a = p_face[0] ? k_a - hand_a + grip_x_a : -k_a - 13'sd1 - hand_a + grip_x_a;
        gu_b = p_face[1] ? k_b - hand_b + grip_x_b : -k_b - 13'sd1 - hand_b + grip_x_b;
        gv_a = m_a + 13'sd10 + grip_y_a;
        gv_b = m_b + 13'sd10 + grip_y_b;
        gun_in_a = p_visible[0] && gu_a >= 0 && gu_a <= 21 && gv_a >= 0 && gv_a <= 11;
        gun_in_b = p_visible[1] && gu_b >= 0 && gu_b <= 21 && gv_b >= 0 && gv_b <= 11;
        gun_u_a = gu_a[4:0]; gun_u_b = gu_b[4:0];
        gun_v_a = gv_a[3:0]; gun_v_b = gv_b[3:0];
        gun_weapon_a = weapon_id[2:0]; gun_weapon_b = weapon_id[5:3];
    end

    wire sprite_opaque_a, sprite_opaque_b;
    wire [11:0] sprite_color_a, sprite_color_b;
    sprite_art sprites (
        .clk(clk), .a_class(sprite_class_a), .a_p2(1'b0), .a_pose(sprite_pose_a), .a_frame(sprite_frame_a), .a_u(sprite_u_a), .a_v(sprite_v_a), .a_opaque(sprite_opaque_a), .a_color(sprite_color_a),
        .b_class(sprite_class_b), .b_p2(1'b1), .b_pose(sprite_pose_b), .b_frame(sprite_frame_b), .b_u(sprite_u_b), .b_v(sprite_v_b), .b_opaque(sprite_opaque_b), .b_color(sprite_color_b)
    );
    wire gun_opaque_a, gun_opaque_b;
    wire [11:0] gun_color_a, gun_color_b;
    gun_art guns (
        .clk(clk), .a_weapon(gun_weapon_a), .a_recoil(|shot_flash[3:0]), .a_u(gun_u_a), .a_v(gun_v_a), .a_opaque(gun_opaque_a), .a_color(gun_color_a),
        .b_weapon(gun_weapon_b), .b_recoil(|shot_flash[7:4]), .b_u(gun_u_b), .b_v(gun_v_b), .b_opaque(gun_opaque_b), .b_color(gun_color_b)
    );

    // Crate art has one ROM port; its frame and bounds travel with the pixel.
    wire signed [12:0] crate_left = crate_falling ? $signed({2'b0, crate_x}) - 13'sd12 : $signed({2'b0, crate_x});
    wire signed [12:0] crate_top = crate_falling ? $signed({2'b0, crate_y}) - 13'sd40 : $signed({2'b0, crate_y});
    wire signed [12:0] crate_u_w = ($signed(world_x) - crate_left) >>> 1;
    wire signed [12:0] crate_v_w = ($signed(world_y) - crate_top) >>> 1;
    wire crate_in = crate_visible && crate_u_w >= 0 && crate_u_w < (crate_falling ? 28 : 16) && crate_v_w >= 0 && crate_v_w < (crate_falling ? 36 : 15);
    wire [4:0] crate_u = crate_u_w[4:0];
    wire [5:0] crate_v = crate_v_w[5:0];
    wire crate_opaque;
    wire [11:0] crate_color;
    prop_art props (.clk(clk), .parachute(crate_falling), .frame(prop_frame), .u(crate_u), .v(crate_v), .opaque(crate_opaque), .color(crate_color));

    // ---- Polar surprises (lead) -----------------------------------------
    // Frame counter for the orca's flicking tail and the bubbles.
    logic [4:0] fx_frames = 5'd0;
    always_ff @(posedge clk) if (tick) fx_frames <= fx_frames + 5'd1;

    // Orca: 56 x 32 picture at 2 world px per pixel, centred on (orca_x, orca_y).
    wire signed [12:0] orca_u_w = ($signed(world_x) - (orca_x - 12'sd56)) >>> 1;
    wire signed [12:0] orca_v_w = ($signed(world_y) - (orca_y - 12'sd32)) >>> 1;
    wire orca_in = orca_leaping && orca_u_w >= 0 && orca_u_w < 56 && orca_v_w >= 0 && orca_v_w < 32;
    wire [5:0] orca_u = orca_left ? 6'd55 - orca_u_w[5:0] : orca_u_w[5:0];
    wire orca_opaque;
    wire [11:0] orca_color;
    orca_art orca_picture (.clk(clk), .frame(fx_frames[3]), .u(orca_in ? orca_u : 6'd63),
        .v(orca_v_w[4:0]), .opaque(orca_opaque), .color(orca_color));

    // Warning in the centre gap (world x 660, sea y 588): a bobbing fin and a
    // pulsing white / cyan foam line, as in the browser game.
    wire signed [11:0] gap_dx = world_x - 12'sd660;
    wire signed [11:0] gap_adx = gap_dx < 0 ? -gap_dx : gap_dx;
    wire signed [11:0] foam = fx_frames[1] ? 12'sd64 : 12'sd48;
    wire signed [11:0] fin_top = fx_frames[3] ? 12'sd568 : 12'sd572;
    wire fin_out = orca_warning && gap_adx < 12'sd10 && world_y >= fin_top && world_y < fin_top + 12'sd18;
    wire fin_in = gap_adx < 12'sd6 && world_y >= fin_top + 12'sd2 && world_y < fin_top + 12'sd16;
    wire foam_white = orca_warning && gap_adx < foam && world_y >= 12'sd586 && world_y < 12'sd592;
    wire foam_cyan = orca_warning && gap_adx < foam + 12'sd12 && world_y >= 12'sd592 && world_y < 12'sd596;

    // Cracking Ice: the chosen platform's top, from just above the surface down.
    logic signed [11:0] crack_x0, crack_x1, crack_y;
    always_ff @(posedge clk) begin
        crack_x0 <= $signed(plat_x0[crack_index*12 +: 12]);
        crack_x1 <= $signed(plat_x1[crack_index*12 +: 12]);
        crack_y  <= $signed(plat_y[crack_index*12 +: 12]);
    end
    wire crack_area = crack_state != 2'd0 && world_x >= crack_x0 && world_x <= crack_x1 &&
                      world_y >= crack_y - 12'sd2 && world_y < crack_y + 12'sd40;
    wire [11:0] crack_u = world_x - crack_x0;
    wire [11:0] crack_v = world_y - crack_y + 12'sd2;
    // Jagged X-shaped cracks every 32 px.
    wire crack_line = crack_u[4:0] == {crack_v[3:0], 1'b0} || crack_u[4:0] == ~{crack_v[3:0], 1'b0};

    logic orca_q, fin_out_q, fin_in_q, foam_white_q, foam_cyan_q;
    logic crack_area_q, crack_line_q, crack_dither_q;
    always_ff @(posedge clk) begin
        orca_q <= orca_in;
        fin_out_q <= fin_out; fin_in_q <= fin_in;
        foam_white_q <= foam_white; foam_cyan_q <= foam_cyan;
        crack_area_q <= crack_area;
        crack_line_q <= crack_line;
        crack_dither_q <= world_x[1] ^ world_y[1];
    end

    logic [11:0] px, py;
    logic sprite_a_q, sprite_b_q, gun_a_q, gun_b_q, crate_q;
    logic chilled_a_q, chilled_b_q, hurt_a_q, hurt_b_q;
    logic [1:0] shock_q, flap_q;
    logic signed [11:0] player_x_q [0:1], player_y_q [0:1];
    logic [7:0] shot_inside_q;
    logic [23:0] shot_color_q;
    logic floe_q, wind_q;
    logic [11:0] plat_q;
    logic [12:0] floe_u_q, floe_v_q;
    logic signed [11:0] floe_w_q;
    integer pidx;
    always_ff @(posedge clk) begin
        px <= world_x; py <= world_y;
        sprite_a_q <= sprite_in_a; sprite_b_q <= sprite_in_b;
        gun_a_q <= gun_in_a; gun_b_q <= gun_in_b; crate_q <= crate_in;
        chilled_a_q <= p_chilled[0] && chilled_strip_a;
        chilled_b_q <= p_chilled[1] && chilled_strip_b;
        hurt_a_q <= p_hurt[0]; hurt_b_q <= p_hurt[1];
        floe_q <= has_floe && world_x >= floe_x && world_x < floe_x + floe_w && world_y >= floe_y && world_y < floe_y + 30;
        floe_u_q <= world_x - floe_x; floe_v_q <= world_y - floe_y;
        floe_w_q <= floe_w;
        wind_q <= has_wind && world_x >= wind_x0 && world_x <= wind_x1 && world_y >= wind_top && world_y <= wind_bottom && world_x[2:0] == 0;
        shock_q <= p_shockwave; flap_q <= p_flap;
        player_x_q[0] <= $signed(p_x[11:0]); player_x_q[1] <= $signed(p_x[23:12]);
        player_y_q[0] <= $signed(p_y[11:0]); player_y_q[1] <= $signed(p_y[23:12]);
        for (pidx=0; pidx<MAX_PLATFORMS; pidx=pidx+1)
            plat_q[pidx] <= plat_valid[pidx] && world_x >= $signed(plat_x0[pidx*12 +: 12]) && world_x <= $signed(plat_x1[pidx*12 +: 12]) && world_y >= $signed(plat_y[pidx*12 +: 12]) && world_y < $signed(plat_y[pidx*12 +: 12]) + 12'sd3;
        for (pidx=0; pidx<MAX_SHOTS; pidx=pidx+1) begin
            shot_inside_q[pidx] <= shot_visible[pidx] && shot_hit(pidx, world_x, world_y, shot_x, shot_y, shot_kind);
            shot_color_q[pidx*3 +: 3] <= shot_kind[pidx*3 +: 3];
        end
    end

    function automatic logic shot_hit(input integer slot, input signed [11:0] wx, wy,
        input [95:0] xs, ys, input [23:0] kinds);
        logic signed [12:0] cx, cy, dx, dy;
        logic [2:0] kind;
        logic [4:0] width;
        logic [3:0] height;
        logic [12:0] abs_dx, abs_dy;
        begin
            cx = $signed(xs[slot*12 +: 12]); cy = $signed(ys[slot*12 +: 12]);
            kind = kinds[slot*3 +: 3];
            case (kind)
                W_PULSE: begin width=14; height=6; end
                W_RAPID: begin width=14; height=4; end
                W_HEAVY: begin width=20; height=8; end
                W_RAIL: begin width=24; height=8; end
                W_LAUNCHER: begin width=20; height=8; end
                W_MACHINE: begin width=16; height=4; end
                W_SHOTGUN: begin width=10; height=6; end
                default: begin width=12; height=12; end
            endcase
            dx = $signed(wx) - cx; dy = $signed(wy) - cy;
            abs_dx = dx < 0 ? -dx : dx;
            abs_dy = dy < 0 ? -dy : dy;
            if (kind == W_SNOWBALL)
                shot_hit = abs_dx <= 13'd5 && abs_dy <= 13'd5 && abs_dx + abs_dy <= 13'd8;
            else if (abs_dx >= ({8'd0, width} >> 1))
                shot_hit = 1'b0;
            else if (abs_dx >= ({8'd0, width} >> 1) - 13'd4)
                shot_hit = abs_dy <= 13'd1;
            else shot_hit = abs_dy < ({9'd0, height} >> 1);
        end
    endfunction

    // Compose the second pipeline stage from the oldest layer to the newest.
    logic [11:0] color;
    logic [2:0] kind_tmp;

    // Approximate the browser's 34% cyan overlay with a one-third RGB blend.
    function automatic [3:0] chilled_channel(input [3:0] source, input [3:0] tint);
        logic [6:0] weighted;
        logic [11:0] scaled;
        begin
            weighted = ({3'd0, source} << 1) + {3'd0, tint};
            scaled = weighted * 12'd85 + 12'd128;
            chilled_channel = scaled[11:8];
        end
    endfunction

    always_comb begin
        kind_tmp = 3'd0;
        color = background;
        if (py >= 12'sd588) begin
            color[11:8] = 4'(({4'd0, background[11:8]} * 8'd9 + 8'd7) >> 4);
            color[7:4]  = 4'(({4'd0, background[7:4]}  * 8'd9 + 8'd14) >> 4);
            color[3:0]  = 4'(({4'd0, background[3:0]}  * 8'd9 + 8'd28) >> 4);
            if (py < 12'sd592) color = 12'h9cd;
        end
        if (wind_q) color = 12'h7cc;
        // Cracking: cracks flicker (the ice shakes). Broken: dark water over
        // the platform with pale cracks, and nothing to stand on.
        if (crack_area_q) begin
            if (crack_state == 2'd1) begin
                if (crack_line_q && fx_frames[1]) color = 12'h124;
                else if (crack_line_q) color = 12'hfff;
            end else begin
                if (crack_dither_q) color = 12'h124;
                if (crack_line_q) color = 12'h5bd;
            end
        end
`ifdef SHOW_PLATFORMS
        if (|plat_q) color = 12'hf0f;
`endif
        if (floe_q) begin
            if (floe_v_q < 13'd2) color = 12'hfff;
            else if (floe_v_q < 13'd4) color = 12'hcff;
            else if (floe_v_q >= 13'd28 || floe_u_q < 13'd2 || floe_u_q >= $signed(floe_w_q)-13'sd2) color = 12'h013;
            else if (floe_u_q < 13'd12 || floe_u_q >= $signed(floe_w_q)-13'sd12) begin
                color = 12'h012;
                if (floe_v_q[2:1] == 2'b01 || floe_v_q[2:1] == 2'b10) color = 12'hfd5;
                if (floe_v_q[2:1] == 2'b00) color = 12'hff2;
            end else if (floe_v_q >= 13'd8 && floe_v_q < 13'd12) color = 12'h9ff;
            else if (floe_v_q >= 13'd14 && floe_v_q < 13'd18) color = 12'h9ff;
            else if (floe_v_q < 13'd8) color = 12'h3ad;
            else color = 12'h158;
        end
        if (crate_q && crate_opaque) begin
            color = crate_color;
            // Golden Fish crate: the same picture in gold.
            if (crate_golden)
                color = {4'd8 + {1'b0, crate_color[11:9]}, 4'd6 + {1'b0, crate_color[7:5]}, 2'b00, crate_color[3:2]};
        end
        if (foam_cyan_q) color = 12'h5ef;
        if (foam_white_q) color = 12'hfff;
        if (fin_out_q) color = fin_in_q ? 12'h235 : 12'h012;
        if (orca_q && orca_opaque) color = orca_color;
        if (sprite_a_q && sprite_opaque_a) begin
            color = sprite_color_a;
            if (chilled_a_q) color = {chilled_channel(sprite_color_a[11:8],4'd7), chilled_channel(sprite_color_a[7:4],4'd15), chilled_channel(sprite_color_a[3:0],4'd15)};
            if (hurt_a_q) color = sprite_color_a;
        end
        if (sprite_b_q && sprite_opaque_b) begin
            color = sprite_color_b;
            if (chilled_b_q) color = {chilled_channel(sprite_color_b[11:8],4'd7), chilled_channel(sprite_color_b[7:4],4'd15), chilled_channel(sprite_color_b[3:0],4'd15)};
            if (hurt_b_q) color = sprite_color_b;
        end
        if (gun_a_q && gun_opaque_a) color = gun_color_a;
        if (gun_b_q && gun_opaque_b) color = gun_color_b;
        for (integer si=0; si<MAX_SHOTS; si=si+1) begin
            if (shot_inside_q[si]) begin
                kind_tmp = shot_color_q[si*3 +: 3];
                case (kind_tmp)
                    W_PULSE: color=12'h7ff;
                    W_RAPID: color=12'hfd5;
                    W_HEAVY: color=12'hf93;
                    W_RAIL: color=12'h5ef;
                    W_LAUNCHER: color=12'hf63;
                    W_MACHINE: color=12'hfc4;
                    W_SHOTGUN: color=12'hf74;
                    default: color=12'hfff;
                endcase
                if (overcharge[si >= 4]) color = 12'hfd3;   // Golden Fish overcharge
            end
        end
        if (shock_q[0] && px >= player_x_q[0]-12'sd28 && px < player_x_q[0]+12'sd60 && py >= player_y_q[0]+12'sd8 && py < player_y_q[0]+12'sd40) begin
            if (py < player_y_q[0]+12'sd10 || py >= player_y_q[0]+12'sd38 || px < player_x_q[0]-12'sd26 || px >= player_x_q[0]+12'sd58) color = 12'h013;
            if (py >= player_y_q[0]+12'sd16 && py < player_y_q[0]+12'sd18 && px >= player_x_q[0]-12'sd20 && px < player_x_q[0]+12'sd52) color = 12'h5ef;
            if (py >= player_y_q[0]+12'sd30 && py < player_y_q[0]+12'sd32 && px >= player_x_q[0]-12'sd20 && px < player_x_q[0]+12'sd52) color = 12'h5ef;
            if (py < player_y_q[0]+12'sd10) color = 12'hfff;
            if (px < player_x_q[0]-12'sd26 || px >= player_x_q[0]+12'sd58) color = 12'hfd5;
        end
        if (shock_q[1] && px >= player_x_q[1]-12'sd28 && px < player_x_q[1]+12'sd60 && py >= player_y_q[1]+12'sd8 && py < player_y_q[1]+12'sd40) begin
            if (py < player_y_q[1]+12'sd10 || py >= player_y_q[1]+12'sd38 || px < player_x_q[1]-12'sd26 || px >= player_x_q[1]+12'sd58) color = 12'h013;
            if (py >= player_y_q[1]+12'sd16 && py < player_y_q[1]+12'sd18 && px >= player_x_q[1]-12'sd20 && px < player_x_q[1]+12'sd52) color = 12'h5ef;
            if (py >= player_y_q[1]+12'sd30 && py < player_y_q[1]+12'sd32 && px >= player_x_q[1]-12'sd20 && px < player_x_q[1]+12'sd52) color = 12'h5ef;
            if (py < player_y_q[1]+12'sd10) color = 12'hfff;
            if (px < player_x_q[1]-12'sd26 || px >= player_x_q[1]+12'sd58) color = 12'hfd5;
        end
        if (flap_q[0] && py >= player_y_q[0]-12'sd8 && py < player_y_q[0]-12'sd6 && px >= player_x_q[0]+12'sd4 && px < player_x_q[0]+12'sd28) color=12'hdff;
        if (flap_q[0] && py >= player_y_q[0]-12'sd2 && py < player_y_q[0] && px >= player_x_q[0]-12'sd4 && px < player_x_q[0]+12'sd36) color=12'h5ef;
        if (flap_q[0] && py >= player_y_q[0]+12'sd6 && py < player_y_q[0]+12'sd8 && px >= player_x_q[0]-12'sd12 && px < player_x_q[0]+12'sd44) color=12'hcff;
        if (flap_q[0] && py >= player_y_q[0]+12'sd14 && py < player_y_q[0]+12'sd16 && px >= player_x_q[0]-12'sd4 && px < player_x_q[0]+12'sd36) color=12'h5ef;
        if (flap_q[1] && py >= player_y_q[1]-12'sd8 && py < player_y_q[1]-12'sd6 && px >= player_x_q[1]+12'sd4 && px < player_x_q[1]+12'sd28) color=12'hdff;
        if (flap_q[1] && py >= player_y_q[1]-12'sd2 && py < player_y_q[1] && px >= player_x_q[1]-12'sd4 && px < player_x_q[1]+12'sd36) color=12'h5ef;
        if (flap_q[1] && py >= player_y_q[1]+12'sd6 && py < player_y_q[1]+12'sd8 && px >= player_x_q[1]-12'sd12 && px < player_x_q[1]+12'sd44) color=12'hcff;
        if (flap_q[1] && py >= player_y_q[1]+12'sd14 && py < player_y_q[1]+12'sd16 && px >= player_x_q[1]-12'sd4 && px < player_x_q[1]+12'sd36) color=12'h5ef;
    end
    always_ff @(posedge clk) rgb <= color;
endmodule
