// Platforms, spawn points and other geometry of each map.  OWNER: Pinyapad.
// >>> STUB: one test map for every map_id. Draw the three real maps. <<<
// See docs/tasks/02-pinyapad.md.  All numbers are WORLD PIXELS; the screen
// shows world (0,0)-(639,479) when the camera is not zoomed.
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
    // {drop_through, left_x, right_x, surface_y}; all zero = unused.
    function automatic [36:0] platform_row(input [1:0] map, input [3:0] n);
        case (n)
            4'd0: platform_row = {1'b1, 12'd230, 12'd410, 12'd147};
            4'd1: platform_row = {1'b1, 12'd70,  12'd250, 12'd264};
            4'd2: platform_row = {1'b1, 12'd390, 12'd570, 12'd264};
            4'd3: platform_row = {1'b0, 12'd8,   12'd235, 12'd378};
            4'd4: platform_row = {1'b0, 12'd405, 12'd632, 12'd378};
            default: platform_row = 37'd0;
        endcase
    endfunction

    for (genvar n = 0; n < 12; n++) begin : platforms
        wire [36:0] row = platform_row(map_id, 4'(n));
        assign plat_valid[n] = row != 37'd0;
        assign plat_drop[n] = row[36];
        assign plat_x0[n*12 +: 12] = row[35:24];
        assign plat_x1[n*12 +: 12] = row[23:12];
        assign plat_y[n*12 +: 12] = row[11:0];
    end

    always_comb begin
        spawn_x = {12'd464, 12'd144};
        spawn_y = {12'd224, 12'd224};     // surface 264 - penguin height 40
        kill_left = -12'sd96;
        kill_right = 12'sd704;
        kill_bottom = 12'sd512;
        has_floe = 1'b0;
        floe_start_x = 12'sd0;
        floe_min_x = 12'sd0;
        floe_max_x = 12'sd0;
        floe_y = 12'sd0;
        floe_w = 12'sd0;
        has_wind = 1'b0;
        wind_x0 = 12'sd0;
        wind_x1 = 12'sd0;
        wind_top = 12'sd0;
        wind_bottom = 12'sd0;
        case (crate_slot)
            3'd0:    begin crate_spawn_x = 10'd198; crate_floor_y = 10'd244; end
            3'd1:    begin crate_spawn_x = 10'd305; crate_floor_y = 10'd127; end
            3'd2:    begin crate_spawn_x = 10'd196; crate_floor_y = 10'd244; end
            3'd3:    begin crate_spawn_x = 10'd315; crate_floor_y = 10'd127; end
            3'd4:    begin crate_spawn_x = 10'd468; crate_floor_y = 10'd244; end
            default: begin crate_spawn_x = 10'd132; crate_floor_y = 10'd244; end
        endcase
    end
endmodule
