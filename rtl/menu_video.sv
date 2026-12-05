// Title, map vote, character select, countdown, pause and result screens.
// OWNER: Pinyapad.  >>> STUB: only writes PAUSE <<<  docs/tasks/02-pinyapad.md
//
// This stub shows the required 2-clock pipeline for text:
//   clock 1: choose character and row, font_rom reads the glyph
//   clock 2: pick the pixel bit and register the colour
module menu_video (
    input  wire        clk,
    input  wire        tick,
    input  wire [9:0]  h, v,
    input  wire [2:0]  screen,          // penguin_pkg::SCR_*
    input  wire [1:0]  countdown,
    input  wire [1:0]  cursor_p1, cursor_p2,
    input  wire [1:0]  ready,
    input  wire [1:0]  result_cursor,
    input  wire [1:0]  map_id,
    input  wire [1:0]  class_p1, class_p2,
    input  wire [1:0]  winner,
    input  wire [3:0]  p_lives,         // {P2, P1}, for the result screen
    output logic       menu_on,         // 1 = this pixel belongs to a menu
    output logic [11:0] rgb
);
    import penguin_pkg::*;

    // "PAUSE", 4x scale: each glyph is 32 x 32 pixels, from (240, 200).
    wire in_text = h >= 10'd240 && h < 10'd400 && v >= 10'd200 && v < 10'd232;
    wire [9:0] tx = h - 10'd240, ty = v - 10'd200;

    logic [6:0] ascii;
    always_comb begin
        case (tx[7:5])
            3'd0: ascii = "P";
            3'd1: ascii = "A";
            3'd2: ascii = "U";
            3'd3: ascii = "S";
            3'd4: ascii = "E";
            default: ascii = " ";
        endcase
    end

    wire [7:0] glyph;
    font_rom font (.clk(clk), .ascii(ascii), .row(ty[4:2]), .bits(glyph));

    logic       in_text_1;
    logic [2:0] column_1;
    always_ff @(posedge clk) begin
        in_text_1 <= in_text;
        column_1 <= tx[4:2];
        menu_on <= screen == SCR_PAUSE && in_text_1 && glyph[3'd7 - column_1];
        rgb <= 12'hfff;
    end
endmodule
