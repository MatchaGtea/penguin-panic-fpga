// Verify arena geometry and crate alignment for every map. Owner: Pinyapad.
`timescale 1ns / 1ps
module tb_arena_maps;
    import penguin_pkg::*;

    logic [1:0] map_id;
    logic [2:0] crate_slot;
    wire [11:0] plat_valid, plat_drop;
    wire [143:0] plat_x0, plat_x1, plat_y;
    wire [23:0] spawn_x, spawn_y;
    wire signed [11:0] kill_left, kill_right, kill_bottom;
    wire has_floe, has_wind;
    wire signed [11:0] floe_start_x, floe_min_x, floe_max_x, floe_w, floe_y;
    wire signed [11:0] wind_x0, wind_x1, wind_top, wind_bottom;
    wire [9:0] crate_spawn_x, crate_floor_y;

    arena_maps dut (.*);

    // Require the entire object's bottom edge to fit on a collision surface.
    function automatic logic supported(input int left_x, width, feet_y);
        supported = 1'b0;
        for (int i = 0; i < MAX_PLATFORMS; i++) begin
            if (plat_valid[i] && left_x >= int'(plat_x0[i*12 +: 12]) &&
                left_x + width <= int'(plat_x1[i*12 +: 12]) &&
                feet_y == int'(plat_y[i*12 +: 12]))
                supported = 1'b1;
        end
    endfunction

    // Compare against browser coordinates so an unscaled or shifted surface
    // cannot pass just because the player spawn happens to be on it.
    task automatic check_surface(input int row, web_x0, web_x1, web_y);
        if (plat_x0[row*12 +: 12] !== 12'(2 * web_x0) ||
            plat_x1[row*12 +: 12] !== 12'(2 * web_x1) ||
            plat_y[row*12 +: 12] !== 12'(2 * web_y))
            $fatal(1, "map %0d: platform %0d does not match the browser surface", map_id, row);
    endtask

    task automatic check_layout(input logic [1:0] map);
        case (map)
            MAP_STONE_FLOE: begin
                check_surface(0, 175, 236, 104);
                check_surface(1, 424, 485, 104);
                check_surface(2, 292, 368, 123);
                check_surface(3, 216, 296, 179);
                check_surface(4, 302, 349, 183);
                check_surface(5, 364, 444, 179);
                check_surface(6, 166, 300, 243);
                check_surface(7, 360, 494, 243);
            end
            MAP_ICE_CAVERN: begin
                check_surface(0, 175, 236, 104);
                check_surface(1, 424, 485, 104);
                check_surface(2, 292, 368, 126);
                check_surface(3, 216, 296, 179);
                check_surface(4, 364, 444, 179);
                check_surface(5, 166, 300, 243);
                check_surface(6, 360, 494, 243);
            end
            default: begin
                check_surface(0, 213, 264, 89);
                check_surface(1, 309, 351, 89);
                check_surface(2, 213, 284, 123);
                check_surface(3, 386, 423, 124);
                check_surface(4, 309, 350, 146);
                check_surface(5, 149, 208, 150);
                check_surface(6, 166, 291, 179);
                check_surface(7, 293, 361, 187);
                check_surface(8, 366, 496, 179);
                check_surface(9, 295, 361, 251);
            end
        endcase
    endtask

    task automatic check_map(
        input logic [1:0] map, input logic [11:0] valid, drop,
        input logic [23:0] expected_x, expected_y
    );
        logic [19:0] seen_crates [0:5];
        map_id = map;
        #1;
        if (plat_valid !== valid || plat_drop !== drop)
            $fatal(1, "map %0d: invalid platform or drop-through mask", map);
        if ({kill_left, kill_right, kill_bottom} !== {-12'sd336, 12'sd1624, 12'sd588})
            $fatal(1, "map %0d: invalid ringout limits", map);

        check_layout(map);
        if (spawn_x !== expected_x || spawn_y !== expected_y)
            $fatal(1, "map %0d: incorrect spawn coordinates or player order", map);

        for (int i = 0; i < MAX_PLATFORMS; i++) begin
            if (!plat_valid[i] &&
                {plat_x0[i*12 +: 12], plat_x1[i*12 +: 12], plat_y[i*12 +: 12]} !== '0)
                $fatal(1, "map %0d: unused platform %0d is not zero", map, i);
            if (plat_valid[i] && plat_x0[i*12 +: 12] >= plat_x1[i*12 +: 12])
                $fatal(1, "map %0d: empty platform %0d", map, i);
        end
        for (int i = 0; i < 2; i++) begin
            if (!supported(int'(spawn_x[i*12 +: 12]), PLAYER_W, int'(spawn_y[i*12 +: 12]) + PLAYER_H))
                $fatal(1, "map %0d: P%0d spawn has no platform", map, i + 1);
        end
        for (int i = 0; i < 6; i++) begin
            crate_slot = 3'(i);
            #1;
            if (!supported(int'(crate_spawn_x), 32, int'(crate_floor_y) + 30))
                $fatal(1, "map %0d: crate slot %0d has no platform", map, i);
            for (int j = 0; j < i; j++) begin
                if (seen_crates[j] == {crate_spawn_x, crate_floor_y})
                    $fatal(1, "map %0d: duplicate crate slots %0d and %0d", map, j, i);
            end
            seen_crates[i] = {crate_spawn_x, crate_floor_y};
        end
        for (int i = 6; i < 8; i++) begin
            crate_slot = 3'(i);
            #1;
            if ({crate_spawn_x, crate_floor_y} !== seen_crates[5])
                $fatal(1, "map %0d: unused crate slot %0d has no safe fallback", map, i);
        end

        if (map == MAP_STONE_FLOE) begin
            if ({has_floe, floe_start_x, floe_min_x, floe_max_x, floe_w, floe_y} !==
                {1'b1, 12'd634, 12'd600, 12'd668, 12'd52, 12'd486})
                $fatal(1, "Stone Floe: floe does not fit the bottom channel");
        end else if ({has_floe, floe_start_x, floe_min_x, floe_max_x, floe_w, floe_y} !== '0)
            $fatal(1, "map %0d: unexpected floe", map);

        if (map == MAP_ICE_CAVERN) begin
            if ({has_wind, wind_x0, wind_x1, wind_top, wind_bottom} !==
                {1'b1, 12'd600, 12'd720, 12'd188, 12'd516})
                $fatal(1, "Ice Cavern: incorrect updraft bounds");
        end else if ({has_wind, wind_x0, wind_x1, wind_top, wind_bottom} !== '0)
            $fatal(1, "map %0d: unexpected wind", map);
    endtask

    initial begin
        crate_slot = 3'd0;
        check_map(MAP_SHIPWRECK, 12'h3ff, 12'h2bf, {12'd848, 12'd440}, {12'd318, 12'd318});
        check_map(MAP_STONE_FLOE, 12'h0ff, 12'h03f, {12'd844, 12'd444}, {12'd446, 12'd446});
        check_map(MAP_ICE_CAVERN, 12'h07f, 12'h01f, {12'd844, 12'd444}, {12'd446, 12'd446});
        check_map(2'd3, 12'h3ff, 12'h2bf, {12'd848, 12'd440}, {12'd318, 12'd318});
        $display("PASS: all arena platforms, player spawns, crate slots, floe and wind");
        $finish;
    end
endmodule
