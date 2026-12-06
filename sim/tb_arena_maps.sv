// Verify arena geometry, crate alignment and jump routes. Owner: Pinyapad.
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

    logic clk = 1'b0;
    logic reset = 1'b1;
    logic [1:0] class_id = CLS_AGILE;
    logic [11:0] keys_pressed = '0;
    wire [23:0] p_y;
    wire [3:0] p_lives;
    localparam logic [5:0] PRESS_UP = 6'b000001 << K_UP;
    localparam logic [5:0] PRESS_DOWN = 6'b000001 << K_DOWN;

    always #5 clk = !clk;

    // Exercise the same class and collision logic as a battle, without weapons.
    arena_game game (
        .clk(clk), .reset(reset), .tick(1'b1), .play_enable(1'b1), .new_match(1'b0),
        .keys_held(12'b0), .keys_pressed(keys_pressed), .class_p1(class_id), .class_p2(class_id),
        .plat_valid(plat_valid), .plat_drop(plat_drop), .plat_x0(plat_x0), .plat_x1(plat_x1),
        .plat_y(plat_y), .spawn_x(spawn_x), .spawn_y(spawn_y),
        .kill_left(kill_left), .kill_right(kill_right), .kill_bottom(kill_bottom),
        .has_floe(has_floe), .floe_start_x(floe_start_x), .floe_min_x(floe_min_x),
        .floe_max_x(floe_max_x), .floe_y(floe_y), .floe_w(floe_w),
        .has_wind(has_wind), .wind_x0(wind_x0), .wind_x1(wind_x1),
        .wind_top(wind_top), .wind_bottom(wind_bottom),
        .fire(2'b0), .weapon_id(6'b0), .p_y(p_y), .p_lives(p_lives)
    );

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

    task automatic frame(input logic [11:0] pressed);
        @(negedge clk);
        keys_pressed = pressed;
        @(posedge clk);
        #1;
    endtask

    task automatic check_jump_route(input logic [1:0] map, penguin_class);
        logic [11:0] surface_y, expected_y;
        @(negedge clk);
        map_id = map;
        class_id = penguin_class;
        reset = 1'b1;
        @(negedge clk);
        reset = 1'b0;

        // Settle on the spawn surface and trigger the second jump near the apex.
        repeat (4) frame('0);
        if (p_y !== spawn_y)
            $fatal(1, "map %0d: failed to settle on spawn surfaces", map);
        frame({PRESS_UP, PRESS_UP});
        repeat (19) frame('0);
        frame({PRESS_UP, PRESS_UP});
        repeat (75) frame('0);

        surface_y = 12'd358;
        if (map == MAP_SHIPWRECK)
            surface_y = penguin_class == CLS_HIGH_JUMPER ? 12'd178 : 12'd246;
        expected_y = surface_y - 12'(PLAYER_H);
        if (p_y[11:0] !== expected_y || (map != MAP_SHIPWRECK && p_y[23:12] !== expected_y))
            $fatal(1, "map %0d class %0d: failed to land on the upper tier (y=%0d,%0d)",
                   map, penguin_class, p_y[11:0], p_y[23:12]);

        if (map != MAP_SHIPWRECK) begin
            frame({PRESS_DOWN, PRESS_DOWN});
            repeat (45) frame('0);
            if (p_y !== spawn_y)
                $fatal(1, "map %0d class %0d: failed to drop back to the spawn tier", map, penguin_class);
        end
        if (p_lives !== {2'(LIVES_START), 2'(LIVES_START)})
            $fatal(1, "map %0d class %0d: a player rang out on the jump route", map, penguin_class);
    endtask

    initial begin
        crate_slot = 3'd0;
        check_map(MAP_SHIPWRECK, 12'h3ff, 12'h2bf, {12'd848, 12'd440}, {12'd318, 12'd318});
        check_map(MAP_STONE_FLOE, 12'h0ff, 12'h03f, {12'd844, 12'd444}, {12'd446, 12'd446});
        check_map(MAP_ICE_CAVERN, 12'h07f, 12'h01f, {12'd844, 12'd444}, {12'd446, 12'd446});
        check_map(2'd3, 12'h3ff, 12'h2bf, {12'd848, 12'd440}, {12'd318, 12'd318});
        $display("PASS: all arena platforms, player spawns, crate slots, floe and wind");
        for (int c = 0; c < 3; c++) begin
            check_jump_route(MAP_SHIPWRECK, 2'(c));
            check_jump_route(MAP_STONE_FLOE, 2'(c));
            check_jump_route(MAP_ICE_CAVERN, 2'(c));
        end
        $display("PASS: all nine arena/class jump routes and lower-stage drop-through");
        $finish;
    end
endmodule
