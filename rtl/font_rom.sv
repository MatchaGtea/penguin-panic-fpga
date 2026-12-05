// 8x8 text font, ASCII 32 (space) .. 95 (underscore). UPPERCASE ONLY.
// Owner: lead. Use one instance per video module that draws text.
// Special glyphs: "#" = infinity, "*" = down arrow, "^" = up arrow.
// A glyph occupies bits[6:2] (5 wide), rows 0..6.
// Synchronous ROM: `bits` is valid ONE clock after ascii/row.
module font_rom (
    input  wire        clk,
    input  wire [6:0]  ascii,
    input  wire [2:0]  row,     // 0 = top
    output logic [7:0] bits     // bits[7] = leftmost pixel
);
    logic [7:0] glyphs [0:511];
    initial $readmemh("font8x8.mem", glyphs);

    wire [6:0] offset = ascii - 7'd32;
    wire       in_range = ascii >= 7'd32 && ascii <= 7'd95;
    always_ff @(posedge clk)
        bits <= glyphs[{in_range ? offset[5:0] : 6'd0, row}];
endmodule
