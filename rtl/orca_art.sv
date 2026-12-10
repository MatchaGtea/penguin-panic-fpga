// Orca picture for the Orca Ambush surprise.  Owner: lead; used by arena_video.
// Data: mem/orca.mem, mem/orca_pal.mem (tools/art_convert.py, orca()).
//   2 frames of 56 x 32, facing right: frame * 1792 + v * 56 + u
// Outputs are valid ONE clock after the inputs.
module orca_art (
    input  wire        clk,
    input  wire        frame,
    input  wire [5:0]  u,
    input  wire [4:0]  v,
    output wire        opaque,
    output wire [11:0] color
);
    logic [5:0]  pixels [0:3583];
    logic [11:0] palette [0:63];
    initial $readmemh("orca.mem", pixels);
    initial $readmemh("orca_pal.mem", palette);

    wire valid = u < 6'd56;
    wire [11:0] address = {frame, 11'd0} - {frame, 8'd0} + {1'b0, v, 6'd0} - {4'd0, v, 3'd0} + {6'd0, u};

    logic [5:0] index;
    logic valid_q;
    always_ff @(posedge clk) begin
        index <= pixels[valid ? address : 12'd0];
        valid_q <= valid;
    end
    assign opaque = valid_q && index != 6'd0;
    assign color = palette[index];
endmodule
