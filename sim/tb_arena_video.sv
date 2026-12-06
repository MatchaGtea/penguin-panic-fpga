module tb_arena_video;
    logic clk = 1'b0;
    always #5 clk = ~clk;

    logic tick = 1'b0;
    logic [9:0] h = 10'd0, v = 10'd0;
    logic [23:0] p_x = 24'd0, p_y = 24'd0;
    logic [1:0] p_face = 2'b01, p_visible = 2'b00;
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

    arena_video dut (
        .clk(clk), .tick(tick), .h(h), .v(v), .map_id(2'd0),
        .class_p1(2'd0), .class_p2(2'd0), .camera_x(12'sd660), .camera_y(12'sd376), .camera_span(9'd256),
        .plat_valid(12'd0), .plat_x0(144'd0), .plat_x1(144'd0), .plat_y(144'd0),
        .has_floe(1'b0), .floe_x(12'sd0), .floe_y(12'sd0), .floe_w(12'sd0),
        .has_wind(1'b0), .wind_x0(12'sd0), .wind_x1(12'sd0), .wind_top(12'sd0), .wind_bottom(12'sd0),
        .p_x(p_x), .p_y(p_y), .p_face(p_face), .p_visible(p_visible), .p_hurt(2'd0), .p_chilled(2'd0),
        .p_shockwave(2'd0), .p_flap(2'd0), .p_anim(6'd0),
        .shot_x(96'd0), .shot_y(96'd0), .shot_visible(8'd0), .shot_flash(8'd0), .shot_right(8'd0), .shot_kind(24'd0),
        .weapon_id(6'd0), .crate_visible(1'b0), .crate_falling(1'b0), .crate_x(10'd0), .crate_y(10'd0), .crate_type(3'd0),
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

    integer frame_tick;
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

        $display("PASS tb_arena_video");
        $finish;
    end
endmodule
