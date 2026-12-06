// Draws the world: background, platforms, floe, crate, penguins, bullets.
// OWNER: Akarawit.  >>> STUB: penguins, crate, bullets are rectangles <<<
// The background (arena_art) is finished.  See docs/tasks/03-akarawit.md.
// Ready-made ROMs for you: sprite_art, gun_art, prop_art.
// Compile with SHOW_PLATFORMS to draw the collision surfaces
// (python3 sim/run.py frame --platforms).
//
// rgb must be the colour of pixel (h, v) exactly 2 clocks after h, v arrive.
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

    logic signed [11:0] px, py;
    always_ff @(posedge clk) begin
        px <= world_x;
        py <= world_y;
    end

    wire [11:0] background;
    arena_art art (.clk(clk), .map_id(map_id), .scene_x(scene_x), .scene_y(scene_y),
                   .color(background));

    function automatic logic in_box(
        input signed [11:0] ax, ay, x0, y0, w, height
    );
        in_box = ax >= x0 && ax < x0 + w && ay >= y0 && ay < y0 + height;
    endfunction

    // ---- clock 2: layer everything, back to front ----------------------
    logic [11:0] color;
    always_comb begin
        color = background;
        if (py >= 12'sd588) begin                // open sea over the picture
            // (picture * 9 + sea 12'h124 * 7) / 16, per channel
            color[11:8] = 4'(({4'd0, background[11:8]} * 8'd9 + 8'd7)  >> 4);
            color[7:4]  = 4'(({4'd0, background[7:4]}  * 8'd9 + 8'd14) >> 4);
            color[3:0]  = 4'(({4'd0, background[3:0]}  * 8'd9 + 8'd28) >> 4);
            if (py < 12'sd592) color = 12'h9cd;
        end
        if (has_wind && (px[2:0] == 3'd0) && px >= wind_x0 && px <= wind_x1 &&
            py >= wind_top && py <= wind_bottom)
            color = 12'h7cc;
`ifdef SHOW_PLATFORMS
        for (int p = 0; p < MAX_PLATFORMS; p++)
            if (plat_valid[p] && px >= $signed(plat_x0[p*12 +: 12]) &&
                px <= $signed(plat_x1[p*12 +: 12]) &&
                py >= $signed(plat_y[p*12 +: 12]) &&
                py < $signed(plat_y[p*12 +: 12]) + 12'sd3)
                color = 12'hf0f;
`endif
        if (has_floe && in_box(px, py, floe_x, floe_y, floe_w, 12'sd10))
            color = 12'h6ef;
        if (crate_visible && in_box(px, py, $signed({2'b0, crate_x}),
                                    $signed({2'b0, crate_y}), 12'sd32, 12'sd30))
            color = 12'hfd4;
        for (int i = 0; i < 2; i++) begin : penguin
            logic signed [11:0] x, y, top, height;
            x = $signed(p_x[i*12 +: 12]);
            y = $signed(p_y[i*12 +: 12]);
            top = p_anim[i*3 +: 3] == ANIM_SLIDE ? y + 12'sd20 : y;
            height = p_anim[i*3 +: 3] == ANIM_SLIDE ? 12'sd20 : 12'sd40;
            if (p_visible[i] && in_box(px, py, x, top, 12'sd32, height))
                color = p_hurt[i] ? 12'hffd : p_chilled[i] ? 12'haef :
                        i == 0 ? 12'h2de : 12'hf75;
            if (p_visible[i] && in_box(px, py, p_face[i] ? x + 12'sd22 : x + 12'sd4,
                                       top + 12'sd6, 12'sd6, 12'sd6))
                color = 12'h013;
            if (p_visible[i] && p_shockwave[i] &&
                in_box(px, py, x - 12'sd50, y + 12'sd36, 12'sd132, 12'sd4))
                color = 12'hfe6;
        end
        for (int s = 0; s < MAX_SHOTS; s++)
            if (shot_visible[s] && in_box(px, py, $signed(shot_x[s*12 +: 12]) - 12'sd3,
                    $signed(shot_y[s*12 +: 12]) - 12'sd2, 12'sd8, 12'sd4))
                color = shot_kind[s*3 +: 3] == W_SNOWBALL ? 12'hfff : 12'hff6;
    end

    always_ff @(posedge clk) rgb <= color;
endmodule
