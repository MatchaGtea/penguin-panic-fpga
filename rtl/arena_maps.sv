// Platforms, spawn points and other geometry of each map.  OWNER: Pinyapad.
// >>> STUB: Shipwreck is used for every map_id. Add Stone Floe and Ice
// Cavern. <<<   See docs/tasks/02-pinyapad.md.
//
// WORLD UNITS = 2 x the browser game's (STAGES in game.js). No offset, no
// other scaling: web {x1:166, x2:291, y:179} is 332 .. 582 at y 358.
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
    output logic [9:0]  crate_floor_y     // crate top when resting (32 x 30)
);
    // {drop_through, left_x, right_x, surface_y}; all zero = unused.
    function automatic [36:0] platform_row(input [1:0] map, input [3:0] n);
        case (n)
            4'd0: platform_row = {1'b1, 12'd426, 12'd528, 12'd178};
            4'd1: platform_row = {1'b1, 12'd618, 12'd702, 12'd178};
            4'd2: platform_row = {1'b1, 12'd426, 12'd568, 12'd246};
            4'd3: platform_row = {1'b1, 12'd772, 12'd846, 12'd248};
            4'd4: platform_row = {1'b1, 12'd618, 12'd700, 12'd292};
            4'd5: platform_row = {1'b1, 12'd298, 12'd416, 12'd300};
            4'd6: platform_row = {1'b0, 12'd332, 12'd582, 12'd358};
            4'd7: platform_row = {1'b1, 12'd586, 12'd722, 12'd374};
            4'd8: platform_row = {1'b0, 12'd732, 12'd992, 12'd358};
            4'd9: platform_row = {1'b1, 12'd590, 12'd722, 12'd502};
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
        spawn_x = {12'd848, 12'd440};
        spawn_y = {12'd318, 12'd318};     // surface 358 - penguin height 40
        kill_left = -12'sd336;
        kill_right = 12'sd1624;
        kill_bottom = 12'sd588;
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
            3'd0:    begin crate_spawn_x = 10'd380; crate_floor_y = 10'd328; end
            3'd1:    begin crate_spawn_x = 10'd866; crate_floor_y = 10'd328; end
            3'd2:    begin crate_spawn_x = 10'd640; crate_floor_y = 10'd344; end
            3'd3:    begin crate_spawn_x = 10'd486; crate_floor_y = 10'd216; end
            3'd4:    begin crate_spawn_x = 10'd649; crate_floor_y = 10'd262; end
            default: begin crate_spawn_x = 10'd646; crate_floor_y = 10'd472; end
        endcase
    end
endmodule
