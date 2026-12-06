// Platforms, spawn points and other geometry of each map.  OWNER: Pinyapad.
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
    import penguin_pkg::*;

    // Use Shipwreck for the unused map ID as well.
    wire [1:0] selected_map = map_id == 2'd3 ? MAP_SHIPWRECK : map_id;

    // {drop_through, left_x, right_x, surface_y}; all zero = unused.
    function automatic [36:0] platform_row(input [1:0] map, input [3:0] n);
        case ({map, n})
            {MAP_SHIPWRECK, 4'd0}:  platform_row = {1'b1, 12'd426, 12'd528, 12'd178};
            {MAP_SHIPWRECK, 4'd1}:  platform_row = {1'b1, 12'd618, 12'd702, 12'd178};
            {MAP_SHIPWRECK, 4'd2}:  platform_row = {1'b1, 12'd426, 12'd568, 12'd246};
            {MAP_SHIPWRECK, 4'd3}:  platform_row = {1'b1, 12'd772, 12'd846, 12'd248};
            {MAP_SHIPWRECK, 4'd4}:  platform_row = {1'b1, 12'd618, 12'd700, 12'd292};
            {MAP_SHIPWRECK, 4'd5}:  platform_row = {1'b1, 12'd298, 12'd416, 12'd300};
            {MAP_SHIPWRECK, 4'd6}:  platform_row = {1'b0, 12'd332, 12'd582, 12'd358};
            {MAP_SHIPWRECK, 4'd7}:  platform_row = {1'b1, 12'd586, 12'd722, 12'd374};
            {MAP_SHIPWRECK, 4'd8}:  platform_row = {1'b0, 12'd732, 12'd992, 12'd358};
            {MAP_SHIPWRECK, 4'd9}:  platform_row = {1'b1, 12'd590, 12'd722, 12'd502};

            {MAP_STONE_FLOE, 4'd0}: platform_row = {1'b1, 12'd350, 12'd472, 12'd208};
            {MAP_STONE_FLOE, 4'd1}: platform_row = {1'b1, 12'd848, 12'd970, 12'd208};
            {MAP_STONE_FLOE, 4'd2}: platform_row = {1'b1, 12'd584, 12'd736, 12'd246};
            {MAP_STONE_FLOE, 4'd3}: platform_row = {1'b1, 12'd432, 12'd592, 12'd358};
            {MAP_STONE_FLOE, 4'd4}: platform_row = {1'b1, 12'd604, 12'd698, 12'd366};
            {MAP_STONE_FLOE, 4'd5}: platform_row = {1'b1, 12'd728, 12'd888, 12'd358};
            {MAP_STONE_FLOE, 4'd6}: platform_row = {1'b0, 12'd332, 12'd600, 12'd486};
            {MAP_STONE_FLOE, 4'd7}: platform_row = {1'b0, 12'd720, 12'd988, 12'd486};


            {MAP_ICE_CAVERN, 4'd0}: platform_row = {1'b1, 12'd350, 12'd472, 12'd208};
            {MAP_ICE_CAVERN, 4'd1}: platform_row = {1'b1, 12'd848, 12'd970, 12'd208};
            {MAP_ICE_CAVERN, 4'd2}: platform_row = {1'b1, 12'd584, 12'd736, 12'd252};
            {MAP_ICE_CAVERN, 4'd3}: platform_row = {1'b1, 12'd432, 12'd592, 12'd358};
            {MAP_ICE_CAVERN, 4'd4}: platform_row = {1'b1, 12'd728, 12'd888, 12'd358};
            {MAP_ICE_CAVERN, 4'd5}: platform_row = {1'b0, 12'd332, 12'd600, 12'd486};
            {MAP_ICE_CAVERN, 4'd6}: platform_row = {1'b0, 12'd720, 12'd988, 12'd486};

            default: platform_row = 37'd0;
        endcase
    endfunction

    for (genvar n = 0; n < 12; n++) begin : platforms
        wire [36:0] row = platform_row(selected_map, 4'(n));
        assign plat_valid[n] = row != 37'd0;
        assign plat_drop[n] = row[36];
        assign plat_x0[n*12 +: 12] = row[35:24];
        assign plat_x1[n*12 +: 12] = row[23:12];
        assign plat_y[n*12 +: 12] = row[11:0];
    end

    // Both lower stages share their start positions. Map-only features are
    // zeroed elsewhere so they cannot carry over across a map change.
    always_comb begin
        spawn_x = selected_map == MAP_SHIPWRECK ? {12'd848, 12'd440} : {12'd844, 12'd444};
        spawn_y = selected_map == MAP_SHIPWRECK ? {12'd318, 12'd318} : {12'd446, 12'd446};
        kill_left = -12'sd336;
        kill_right = 12'sd1624;
        kill_bottom = 12'sd588;
        has_floe = selected_map == MAP_STONE_FLOE;
        floe_start_x = has_floe ? 12'sd634 : 12'sd0;
        floe_min_x = has_floe ? 12'sd600 : 12'sd0;
        floe_max_x = has_floe ? 12'sd668 : 12'sd0;
        floe_y = has_floe ? 12'sd486 : 12'sd0;
        floe_w = has_floe ? 12'sd52 : 12'sd0;
        has_wind = selected_map == MAP_ICE_CAVERN;
        wind_x0 = has_wind ? 12'sd600 : 12'sd0;
        wind_x1 = has_wind ? 12'sd720 : 12'sd0;
        wind_top = has_wind ? 12'sd188 : 12'sd0;
        wind_bottom = has_wind ? 12'sd516 : 12'sd0;
    end

    // A slot stores the top-left X and the supporting platform index. Derive
    // the resting Y from that platform to keep crate bottoms on the surface.
    logic [3:0] crate_platform;
    always_comb begin
        case (selected_map)
            MAP_STONE_FLOE: begin
                case (crate_slot)
                    3'd0:    begin crate_spawn_x = 10'd380; crate_platform = 4'd6; end
                    3'd1:    begin crate_spawn_x = 10'd930; crate_platform = 4'd7; end
                    3'd2:    begin crate_spawn_x = 10'd644; crate_platform = 4'd2; end
                    3'd3:    begin crate_spawn_x = 10'd395; crate_platform = 4'd0; end
                    3'd4:    begin crate_spawn_x = 10'd893; crate_platform = 4'd1; end
                    default: begin crate_spawn_x = 10'd792; crate_platform = 4'd5; end
                endcase
            end
            MAP_ICE_CAVERN: begin
                case (crate_slot)
                    3'd0:    begin crate_spawn_x = 10'd380; crate_platform = 4'd5; end
                    3'd1:    begin crate_spawn_x = 10'd930; crate_platform = 4'd6; end
                    3'd2:    begin crate_spawn_x = 10'd644; crate_platform = 4'd2; end
                    3'd3:    begin crate_spawn_x = 10'd496; crate_platform = 4'd3; end
                    3'd4:    begin crate_spawn_x = 10'd893; crate_platform = 4'd1; end
                    default: begin crate_spawn_x = 10'd792; crate_platform = 4'd4; end
                endcase
            end
            default: begin
                case (crate_slot)
                    3'd0:    begin crate_spawn_x = 10'd380; crate_platform = 4'd6; end
                    3'd1:    begin crate_spawn_x = 10'd866; crate_platform = 4'd8; end
                    3'd2:    begin crate_spawn_x = 10'd640; crate_platform = 4'd7; end
                    3'd3:    begin crate_spawn_x = 10'd486; crate_platform = 4'd2; end
                    3'd4:    begin crate_spawn_x = 10'd649; crate_platform = 4'd4; end
                    default: begin crate_spawn_x = 10'd646; crate_platform = 4'd9; end
                endcase
            end
        endcase
    end
    wire [36:0] crate_surface = platform_row(selected_map, crate_platform);
    assign crate_floor_y = crate_surface[9:0] - 10'd30;
endmodule
