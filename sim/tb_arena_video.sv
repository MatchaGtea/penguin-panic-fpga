module tb_arena_video;
    logic clk = 1'b0;
    always #5 clk = ~clk;

    logic tick = 1'b0;
    logic [9:0] h = 10'd0, v = 10'd0;
    logic [23:0] p_x = 24'd0, p_y = 24'd0;
    logic [1:0] p_face = 2'b01, p_visible = 2'b00, p_chilled = 2'b00;
    logic [1:0] class_p1 = 2'd0, class_p2 = 2'd0;
    logic [1:0] p_shockwave = 2'b00, p_flap = 2'b00;
    logic [5:0] weapon_id = 6'd0;
    logic [95:0] shot_x = 96'd0, shot_y = 96'd0;
    logic [7:0] shot_visible = 8'd0;
    logic crate_visible = 1'b0, crate_falling = 1'b0;
    logic [9:0] crate_x = 10'd0, crate_y = 10'd0;
    logic has_floe = 1'b0;
    logic signed [11:0] floe_x = 12'sd0, floe_y = 12'sd0, floe_w = 12'sd52;
    logic [2:0] gun_test_weapon = 3'd0;
    logic [4:0] gun_test_u = 5'd5;
    logic [3:0] gun_test_v = 4'd5;
    wire gun_reference_opaque;
    wire [11:0] gun_reference_color;
    logic compare_background = 1'b1;
    wire [11:0] rgb;
    logic [11:0] expected_q;
    logic expected_valid = 1'b0;

    wire signed [11:0] world_x = 12'sd660 + ($signed({2'b00,h}) - 12'sd320);
    wire signed [11:0] world_y = 12'sd376 + ($signed({2'b00,v}) - 12'sd240);
    wire [8:0] scene_x = world_x < 0 ? 9'd0 : world_x >= 1320 ? 9'd329 : world_x[10:2];
    wire [7:0] scene_y = world_y < 0 ? 8'd0 : world_y >= 700 ? 8'd174 : world_y[9:2];
    wire [11:0] reference_rgb;
    arena_art reference (.clk(clk), .map_id(2'd0), .scene_x(scene_x), .scene_y(scene_y), .color(reference_rgb));
    gun_art gun_reference (
        .clk(clk), .a_weapon(gun_test_weapon), .a_recoil(1'b0), .a_u(gun_test_u), .a_v(gun_test_v),
        .a_opaque(gun_reference_opaque), .a_color(gun_reference_color),
        .b_weapon(3'd0), .b_recoil(1'b0), .b_u(5'd0), .b_v(4'd0), .b_opaque(), .b_color()
    );

    arena_video dut (
        .clk(clk), .tick(tick), .h(h), .v(v), .map_id(2'd0),
        .class_p1(class_p1), .class_p2(class_p2), .camera_x(12'sd660), .camera_y(12'sd376), .camera_span(9'd256),
        .plat_valid(12'd0), .plat_x0(144'd0), .plat_x1(144'd0), .plat_y(144'd0),
        .has_floe(has_floe), .floe_x(floe_x), .floe_y(floe_y), .floe_w(floe_w),
        .has_wind(1'b0), .wind_x0(12'sd0), .wind_x1(12'sd0), .wind_top(12'sd0), .wind_bottom(12'sd0),
        .p_x(p_x), .p_y(p_y), .p_face(p_face), .p_visible(p_visible), .p_hurt(2'd0), .p_chilled(p_chilled),
        .p_shockwave(p_shockwave), .p_flap(p_flap), .p_anim(6'd0),
        .shot_x(shot_x), .shot_y(shot_y), .shot_visible(shot_visible), .shot_flash(8'd0), .shot_right(8'd0), .shot_kind(24'd0),
        .weapon_id(weapon_id), .crate_visible(crate_visible), .crate_falling(crate_falling), .crate_x(crate_x), .crate_y(crate_y), .crate_type(3'd0),
        .rgb(rgb)
    );

    // Compare the first pipeline stage (background ROM) with the registered
    // arena output while the sprite layer is disabled.
    always @(posedge clk) begin
        expected_q <= reference_rgb;
        expected_valid <= 1'b1;
        #1;
        if (compare_background && expected_valid && rgb !== expected_q)
            $fatal(1, "background latency mismatch: got %h expected %h", rgb, expected_q);
    end

    integer frame_tick, weapon_test, hand_x, grip_x, grip_y, gun_k, gun_m, out_x, out_y, picture_fd;
    initial begin
        repeat (4) @(negedge clk);
        h = 10'd300; v = 10'd210;
        repeat (4) @(negedge clk);

        // At this screen point the player's idle frame zero has opaque u=5,v=14.
        // p_x=644,p_y=336 and facing right map that source pixel to h=300,v=210.
        compare_background = 1'b0;
        p_x[11:0] = 12'd644;
        p_y[11:0] = 12'd336;
        p_visible[0] = 1'b1;
        repeat (3) @(posedge clk);
        #1;
        if (rgb !== 12'h113)
            $fatal(1, "visible penguin pixel missing or misplaced: got %h expected 113", rgb);

        // Idle frame zero lasts ten ticks. The selected pixel is transparent
        // in frame one, so it must reveal the background after the ROM pipeline.
        for (frame_tick = 0; frame_tick < 10; frame_tick = frame_tick + 1) begin
            @(negedge clk) tick = 1'b1;
            @(negedge clk) tick = 1'b0;
        end
        repeat (3) @(posedge clk);
        #1;
        if (rgb !== reference_rgb)
            $fatal(1, "idle animation did not advance on tick: got %h expected background %h", rgb, reference_rgb);

        // Chilled overlay matches the browser's cyan tint (120,240,255) at
        // approximately 34% opacity. This source pixel is #aff, blended to #9ff.
        @(negedge clk);
        p_chilled[0] = 1'b1;
        h = 10'd320; v = 10'd198;
        repeat (3) @(posedge clk);
        #1;
        if (rgb !== 12'h9ff) $fatal(1, "chilled tint mismatch: got %h expected 9ff", rgb);

        // The pulse gun overlays the player at its checked source pixel u=6,v=3.
        @(negedge clk);
        p_chilled[0] = 1'b0;
        weapon_id[2:0] = 3'd0;
        h = 10'd328; v = 10'd210;
        repeat (3) @(posedge clk);
        #1;
        if (rgb !== 12'h113) $fatal(1, "held gun pixel mismatch: got %h expected 113", rgb);

        // Pulse projectile color and center position are checked independently
        // above the penguin and gun layers.
        @(negedge clk);
        p_visible[0] = 1'b0;
        shot_x[11:0] = 12'd690; shot_y[11:0] = 12'd356;
        shot_visible[0] = 1'b1;
        h = 10'd350; v = 10'd220;
        repeat (3) @(posedge clk);
        #1;
        if (rgb !== 12'h7ff) $fatal(1, "pulse projectile mismatch: got %h expected 7ff", rgb);

        // Falling crate source pixel u=12,v=2 is opaque in parachute frame 0.
        @(negedge clk);
        shot_visible[0] = 1'b0;
        crate_visible = 1'b1; crate_falling = 1'b1;
        crate_x = 10'd668; crate_y = 10'd382;
        h = 10'd340; v = 10'd210;
        repeat (3) @(posedge clk);
        #1;
        if (rgb !== 12'heff) $fatal(1, "falling crate pixel mismatch: got %h expected eff", rgb);

        // The floe's snow cap is white and is positioned from world geometry.
        @(negedge clk);
        crate_visible = 1'b0; crate_falling = 1'b0;
        has_floe = 1'b1; floe_x = 12'sd640; floe_y = 12'sd346; floe_w = 12'sd52;
        h = 10'd320; v = 10'd210;
        repeat (3) @(posedge clk);
        #1;
        if (rgb !== 12'hfff) $fatal(1, "floe snow cap mismatch: got %h expected fff", rgb);
        @(negedge clk);
        h = 10'd320; v = 10'd218;
        repeat (3) @(posedge clk);
        #1;
        if (rgb !== 12'h9ff) $fatal(1, "floe ice facet mismatch: got %h expected 9ff", rgb);

        // Check the held-gun placement for each weapon against the same ROM.
        // The selected source coordinate (5,5) is opaque for all seven guns.
        @(negedge clk);
        has_floe = 1'b0; crate_visible = 1'b0; p_visible = 2'b01;
        p_chilled = 2'b00; p_shockwave = 2'b00; p_flap = 2'b00;
        p_x[11:0] = 12'd644; p_y[11:0] = 12'd336;
        p_face = 2'b01; class_p1 = 2'd1;
        for (weapon_test = 0; weapon_test < 7; weapon_test = weapon_test + 1) begin
            case (weapon_test)
                2: begin grip_x=5; grip_y=8; end
                4: begin grip_x=7; grip_y=8; end
                6: begin grip_x=5; grip_y=7; end
                default: begin grip_x=6; grip_y=8; end
            endcase
            hand_x = 5;
            gun_k = hand_x + 5 - grip_x;
            gun_m = 5 - 10 - grip_y;
            @(negedge clk);
            weapon_id = {3'd0, weapon_test[2:0]};
            gun_test_weapon = weapon_test[2:0];
            h = 10'd320 + (gun_k * 2);
            v = 10'd240 + (gun_m * 2);
            repeat (3) @(posedge clk);
            #1;
            if (!gun_reference_opaque) $fatal(1, "gun ROM coordinate unexpectedly transparent: weapon %0d", weapon_test);
            if (rgb !== gun_reference_color)
                $fatal(1, "held gun placement mismatch for weapon %0d: got %h expected %h", weapon_test, rgb, gun_reference_color);
        end

        // Save one direct arena_video frame with several layers present. This
        // artifact is used by the report and does not change the test results.
        @(negedge clk);
        has_floe = 1'b1; floe_x = 12'sd640; floe_y = 12'sd410; floe_w = 12'sd52;
        crate_visible = 1'b1; crate_falling = 1'b1; crate_x = 10'd700; crate_y = 10'd420;
        p_visible = 2'b11; p_chilled = 2'b01; p_shockwave = 2'b01; p_flap = 2'b10;
        p_x[11:0] = 12'd500; p_x[23:12] = 12'd800;
        p_y[11:0] = 12'd300; p_y[23:12] = 12'd300;
        class_p1 = 2'd1; class_p2 = 2'd2;
        weapon_id = {3'd1,3'd2};
        shot_x[11:0] = 12'd700; shot_y[11:0] = 12'd360; shot_visible = 8'b00000001;
        picture_fd = $fopen("../build/akarawit-frame.rgb", "wb");
        if (picture_fd == 0) $fatal(1, "cannot create arena preview image");
        for (out_y = 0; out_y < 480; out_y = out_y + 1) begin
            for (out_x = 0; out_x < 640; out_x = out_x + 1) begin
                @(negedge clk);
                h = out_x[9:0]; v = out_y[9:0];
                @(posedge clk); @(posedge clk); #1;
                $fwrite(picture_fd, "%c%c%c", {rgb[11:8],rgb[11:8]}, {rgb[7:4],rgb[7:4]}, {rgb[3:0],rgb[3:0]});
            end
        end
        $fclose(picture_fd);

        $display("PASS tb_arena_video");
        $finish;
    end
endmodule
