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

    task automatic check_map(input logic [1:0] map, input logic [11:0] valid, drop);
        logic [19:0] seen_crates [0:5];
        map_id = map;
        #1;
        if (plat_valid !== valid || plat_drop !== drop)
            $fatal(1, "map %0d: invalid platform or drop-through mask", map);
        if ({kill_left, kill_right, kill_bottom} !== {-12'sd336, 12'sd1624, 12'sd588})
            $fatal(1, "map %0d: invalid ringout limits", map);

        for (int i = 0; i < MAX_PLATFORMS; i++) begin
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
        crate_slot = 3'd7;
        #1;
        if ({crate_spawn_x, crate_floor_y} !== seen_crates[5])
            $fatal(1, "map %0d: unused crate slot has no safe fallback", map);

        if (map == MAP_STONE_FLOE) begin
            if (has_floe !== 1'b1 || floe_start_x < floe_min_x || floe_start_x > floe_max_x ||
                {floe_min_x, floe_max_x, floe_w, floe_y} !== {12'd600, 12'd668, 12'd52, 12'd486})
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
        check_map(MAP_SHIPWRECK, 12'h3ff, 12'h2bf);
        check_map(MAP_STONE_FLOE, 12'h0ff, 12'h03f);
        check_map(MAP_ICE_CAVERN, 12'h07f, 12'h01f);
        check_map(2'd3, 12'h3ff, 12'h2bf);
        $display("PASS: all arena platforms, player spawns, crate slots, floe and wind");
        $finish;
    end
endmodule
