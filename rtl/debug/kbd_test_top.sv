// Displays decoded keyboard state on LEDs and VGA sync for bench testing. Owner: Korn.
module kbd_test_top (
    input  wire        CLK100MHZ,
    input  wire        PS2_CLK,
    input  wire        PS2_DATA,
    input  wire        BTN0,
    output wire [15:0] LED,
    output wire [3:0]  VGA_R,
    output wire [3:0]  VGA_G,
    output wire [3:0]  VGA_B,
    output wire        VGA_HS,
    output wire        VGA_VS
);
    wire pixel_clock, locked, reset;
    wire [9:0] h, v;
    wire blank, hsync_n, vsync_n, tick;
    wire [7:0] scan_code;
    wire scan_valid, pause_pressed;
    wire [11:0] held, pressed;

    arena_pixel_clock clock_gen (.clock100(CLK100MHZ), .pixel_clock(pixel_clock), .locked(locked));
    reset_sync resets (.clk(pixel_clock), .locked(locked), .sw0(BTN0),
                       .reset(reset), .clear_match());
    keyboard_rx receiver (.clk(pixel_clock), .reset(reset), .ps2_clk(PS2_CLK),
                          .ps2_data(PS2_DATA), .scan_code(scan_code), .scan_valid(scan_valid));
    key_decoder decoder (.clk(pixel_clock), .reset(reset), .tick(tick),
                         .scan_code(scan_code), .scan_valid(scan_valid), .held(held),
                         .pressed(pressed), .pause_pressed(pause_pressed));
    vga_timing timing (.clk(pixel_clock), .h(h), .v(v), .blank(blank),
                       .hsync_n(hsync_n), .vsync_n(vsync_n), .tick(tick));

    assign LED[11:0] = held;
    assign LED[15:12] = scan_code[3:0];
    assign {VGA_R, VGA_G, VGA_B} = blank ? 12'h000 : {scan_code[3:0], scan_code[7:4], held[3:0]};
    assign VGA_HS = hsync_n;
    assign VGA_VS = vsync_n;
endmodule
