module arena_top (
    input wire CLK100MHZ, BTNL, BTNR, BTNU, BTNC, BTND,
    input wire [0:0] SW,
    output logic [3:0] VGA_R, VGA_G, VGA_B,
    output logic VGA_HS, VGA_VS
);
    wire pixel_clock, locked;
    arena_pixel_clock clocking_inst (.clock100(CLK100MHZ), .pixel_clock(pixel_clock), .locked(locked));

    // Digilent's 25 MHz example, 800 clocks x 525 lines = 59.52 Hz.
    logic [9:0] h = 0, v = 0;
    wire tick = h == 0 && v == 480;
    wire blank = h >= 640 || v >= 480;
    logic blank_delayed = 1, hs_delayed = 1, vs_delayed = 1;

    (* ASYNC_REG = "TRUE" *) logic [6:0] inputs_meta = 0, inputs_sync = 0;
    wire left = inputs_sync[0], right = inputs_sync[1], fire = inputs_sync[3];
    wire reset = inputs_sync[5] || !inputs_sync[6];
    wire [1:0] actions = {inputs_sync[4], inputs_sync[2]};
    logic [16:0] debounce_count [0:1];
    logic [1:0] stable = 0, pending = 0;
    wire [1:0] press;
    wire jump = pending[0] || press[0], drop = pending[1] || press[1];

    for (genvar key = 0; key < 2; key = key + 1) begin : action_input
        assign press[key] = actions[key] && !stable[key] && debounce_count[key] == 17'd124999;
        always @(posedge pixel_clock) begin
            if (reset || actions[key] == stable[key] || debounce_count[key] == 17'd124999)
                debounce_count[key] <= 0;
            else debounce_count[key] <= debounce_count[key] + 1'b1;
            if (reset) stable[key] <= 0;
            else if (debounce_count[key] == 17'd124999) stable[key] <= actions[key];
            if (reset || tick) pending[key] <= 0;
            else if (press[key]) pending[key] <= 1;
        end
    end

    wire signed [11:0] p1x, p1y, cpu_x, cpu_y, camera_x, camera_y;
    wire p1_right, cpu_right, p1_hurt, cpu_hurt, p1_visible, cpu_visible;
    wire [95:0] shot_x, shot_y;
    wire [7:0] shot_visible, shot_flash;
    wire [23:0] shot_kind;
    wire [2:0] p1_weapon, crate_type;
    wire [4:0] p1_ammo;
    wire [8:0] camera_span;
    wire crate_visible, crate_falling;
    wire [9:0] crate_x, crate_y;
    wire [1:0] p1_lives, cpu_lives;
    wire [11:0] rgb;

    always @(posedge pixel_clock) begin
        inputs_meta <= {locked, SW[0], BTND, BTNC, BTNU, BTNR, BTNL};
        inputs_sync <= inputs_meta;
        blank_delayed <= blank;
        hs_delayed <= !(h >= 656 && h < 752);
        vs_delayed <= !(v >= 490 && v < 492);
        VGA_HS <= hs_delayed;
        VGA_VS <= vs_delayed;
        {VGA_R, VGA_G, VGA_B} <= blank_delayed ? 12'h000 : rgb;
        if (h == 799) begin
            h <= 0;
            v <= v == 524 ? 0 : v + 1'b1;
        end else h <= h + 1'b1;
    end

    arena_game game (.clk(pixel_clock), .reset(reset), .*);
    arena_camera camera (.clk(pixel_clock), .tick(tick && p1_lives != 0 && cpu_lives != 0), .*);
    arena_video video (.clk(pixel_clock), .*);
endmodule
