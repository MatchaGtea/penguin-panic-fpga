// Turns PS/2 set-2 scan codes into game keys for two players. Owner: lead.
//
//   held    : bit is 1 while the key is down.
//   pressed : bit is set on a NEW press and stays set until the next frame
//             tick, so game logic that samples on tick never misses a tap.
//             Keyboard auto-repeat does not create new presses.
//
//   Bit order, per player: 0 left, 1 right, 2 up, 3 down, 4 shoot, 5 dash
//   [5:0] = P1 (A D W S, Left Shift, Left Ctrl)
//   [11:6] = P2 (arrows, Right Shift, Right Ctrl)
//   pause_pressed : Esc or P.
//   Shift and Ctrl travel in the USB modifier byte, so they do not use up
//   the 6-key limit of a USB boot keyboard.
module key_decoder (
    input  wire         clk,
    input  wire         reset,
    input  wire         tick,
    input  wire  [7:0]  scan_code,
    input  wire         scan_valid,
    output logic [11:0] held,
    output logic [11:0] pressed,
    output logic        pause_pressed
);
    logic break_seen;      // F0 : next code is a key release
    logic extended_seen;   // E0 : next code is an extended key (arrows)
    logic [1:0] pause_held;
    logic [2:0] skip;      // bytes left of the Pause/Break sequence

    // 0..11 = player keys, 12 = Esc, 13 = P, 15 = not used
    logic [3:0] key;
    always_comb begin
        case ({extended_seen, scan_code})
            9'h01C: key = 4'd0;   // A
            9'h023: key = 4'd1;   // D
            9'h01D: key = 4'd2;   // W
            9'h01B: key = 4'd3;   // S
            9'h012: key = 4'd4;   // Left Shift (E0 12 is a fake shift, not mapped)
            9'h014: key = 4'd5;   // Left Ctrl
            9'h16B: key = 4'd6;   // Left arrow
            9'h174: key = 4'd7;   // Right arrow
            9'h175: key = 4'd8;   // Up arrow
            9'h172: key = 4'd9;   // Down arrow
            9'h059, 9'h159: key = 4'd10;  // Right Shift: the Nexys A7 USB bridge sends E0 59
            9'h114: key = 4'd11;  // Right Ctrl
            9'h076: key = 4'd12;  // Esc
            9'h04D: key = 4'd13;  // P
            default: key = 4'd15;
        endcase
    end

    always_ff @(posedge clk) begin
        if (reset) begin
            break_seen <= 1'b0;
            extended_seen <= 1'b0;
            skip <= '0;
            held <= '0;
            pressed <= '0;
            pause_held <= '0;
            pause_pressed <= 1'b0;
        end else begin
            // Clear first: a press arriving in the same clock is kept.
            if (tick) begin
                pressed <= '0;
                pause_pressed <= 1'b0;
            end
            if (scan_valid) begin
                // Pause/Break sends E1 14 77 E1 F0 14 F0 77 and nothing on release.
                // Skip it, or its 14 would read as Left Ctrl (P1 dash).
                if (skip != 0) begin
                    skip <= skip - 1'b1;
                end else if (scan_code == 8'hE1) begin
                    skip <= 3'd7;
                end else if (scan_code == 8'hF0) begin
                    break_seen <= 1'b1;
                end else if (scan_code == 8'hE0) begin
                    extended_seen <= 1'b1;
                end else begin
                    break_seen <= 1'b0;
                    extended_seen <= 1'b0;
                    if (scan_code == 8'hAA) begin          // keyboard re-plugged
                        held <= '0;
                        pause_held <= '0;
                    end else if (key < 4'd12) begin
                        held[key] <= !break_seen;
                        if (!break_seen && !held[key]) pressed[key] <= 1'b1;
                    end else if (key == 4'd12 || key == 4'd13) begin
                        pause_held[key[0]] <= !break_seen;
                        if (!break_seen && !pause_held[key[0]]) pause_pressed <= 1'b1;
                    end
                end
            end
        end
    end
endmodule
