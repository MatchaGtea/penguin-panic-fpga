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
    output wire        VGA_VS,
    output logic [6:0] SEG,     // CG..CA, active low
    output wire        DP,
    output logic [7:0] AN       // digit enables, active low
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

    // 7-segment display: the last four bytes from the keyboard in hex, newest on
    // the right, e.g. Right Ctrl pressed shows "xx xx E0 14".
    logic [31:0] history;
    logic [17:0] refresh = '0;
    always_ff @(posedge pixel_clock) begin
        refresh <= refresh + 1'b1;
        if (reset) history <= '0;
        else if (scan_valid) history <= {history[23:0], scan_code};
    end

    wire [2:0] digit = refresh[17:15];          // about 1.3 ms per digit
    wire [3:0] nibble = history[digit * 4 +: 4];
    assign DP = 1'b1;
    always_comb begin
        AN = ~(8'b1 << digit);
        case (nibble)                            // gfedcba, 0 = segment on
            4'h0: SEG = 7'b1000000; 4'h1: SEG = 7'b1111001;
            4'h2: SEG = 7'b0100100; 4'h3: SEG = 7'b0110000;
            4'h4: SEG = 7'b0011001; 4'h5: SEG = 7'b0010010;
            4'h6: SEG = 7'b0000010; 4'h7: SEG = 7'b1111000;
            4'h8: SEG = 7'b0000000; 4'h9: SEG = 7'b0010000;
            4'hA: SEG = 7'b0001000; 4'hB: SEG = 7'b0000011;
            4'hC: SEG = 7'b1000110; 4'hD: SEG = 7'b0100001;
            4'hE: SEG = 7'b0000110; default: SEG = 7'b0001110;  // F
        endcase
    end
endmodule
