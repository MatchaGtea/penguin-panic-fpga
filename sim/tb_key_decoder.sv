// PS/2 bytes in, game keys out. Owner after hand-off: Korn (extend freely).
`timescale 1ns / 1ps
module tb_key_decoder;
    reg clk = 0, reset = 1, tick = 0;
    reg ps2_clk = 1, ps2_data = 1;
    wire [7:0] scan_code;
    wire scan_valid, pause_pressed;
    wire [11:0] held, pressed;

    keyboard_rx rx (.clk(clk), .reset(reset), .ps2_clk(ps2_clk), .ps2_data(ps2_data),
                    .scan_code(scan_code), .scan_valid(scan_valid));
    key_decoder dut (.clk(clk), .reset(reset), .tick(tick), .scan_code(scan_code),
                     .scan_valid(scan_valid), .held(held), .pressed(pressed),
                     .pause_pressed(pause_pressed));
    always #20 clk = !clk;

    `include "../sim/ps2_keyboard.svh"

    task end_frame;
        begin
            @(negedge clk) tick = 1;
            @(negedge clk) tick = 0;
        end
    endtask

    task expect_keys(input [11:0] want_held, input [11:0] want_pressed, input [255:0] what);
        begin
            if (held !== want_held || pressed !== want_pressed)
                $fatal(1, "%0s: held=%b pressed=%b", what, held, pressed);
        end
    endtask

    reg [8:0] code [0:11];
    initial begin
        // order must match the bit order in key_decoder
        code[0] = 9'h01C; code[1] = 9'h023; code[2] = 9'h01D; code[3] = 9'h01B;
        code[4] = 9'h021; code[5] = 9'h02A; code[6] = 9'h16B; code[7] = 9'h174;
        code[8] = 9'h175; code[9] = 9'h172; code[10] = 9'h054; code[11] = 9'h05B;
        repeat (5) @(negedge clk);
        reset = 0;

        for (int k = 0; k < 12; k++) begin
            ps2_press(code[k]);
            expect_keys(12'b1 << k, 12'b1 << k, "press");
            end_frame;
            expect_keys(12'b1 << k, 12'b0, "held after tick");
            ps2_press(code[k]);                     // auto-repeat
            expect_keys(12'b1 << k, 12'b0, "repeat is not a new press");
            ps2_release(code[k]);
            expect_keys(12'b0, 12'b0, "release");
        end

        // A tap shorter than one frame must still be seen.
        ps2_press(code[2]);
        ps2_release(code[2]);
        expect_keys(12'b0, 12'b100, "short tap kept until tick");
        end_frame;

        // Six keys at once.
        for (int k = 0; k < 3; k++) begin ps2_press(code[k * 2]); ps2_press(code[6 + k]); end
        if (held !== 12'b000111_010101) $fatal(1, "multi key: %b", held);
        for (int k = 0; k < 3; k++) begin ps2_release(code[k * 2]); ps2_release(code[6 + k]); end

        // Numpad 4 (6B without E0) is not an arrow.
        ps2_press(9'h06B);
        if (held !== 12'b0) $fatal(1, "numpad must be ignored");
        ps2_release(9'h06B);

        ps2_press(9'h076);
        if (!pause_pressed) $fatal(1, "Esc did not pause");
        end_frame;
        ps2_press(9'h076);
        if (pause_pressed) $fatal(1, "held Esc repeated");
        ps2_release(9'h076);
        ps2_press(9'h04D);
        if (!pause_pressed) $fatal(1, "P did not pause");

        $display("PASS: 12 player keys, taps, repeats, pause");
        $finish;
    end
endmodule
