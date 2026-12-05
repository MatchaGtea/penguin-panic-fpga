// Weapon crate pictures.  Owner: lead; used by arena_video.
// Data: mem/prop.mem, mem/prop_pal.mem.
//   parachute = 0 : crate on the ground, 16 x 15
//   parachute = 1 : falling crate, 28 x 36, frame 0..3
// Outputs are valid ONE clock after the inputs.
module prop_art (
    input  wire        clk,
    input  wire        parachute,
    input  wire [1:0]  frame,
    input  wire [4:0]  u,
    input  wire [5:0]  v,
    output wire        opaque,
    output wire [11:0] color
);
    // crate: v * 16 + u      parachute: 240 + frame * 1008 + v * 28 + u
    logic [5:0]  pixels [0:4271];
    logic [11:0] palette [0:63];
    initial $readmemh("prop.mem", pixels);
    initial $readmemh("prop_pal.mem", palette);

    wire valid = parachute ? (u < 5'd28 && v < 6'd36) : (u < 5'd16 && v < 6'd15);
    wire [12:0] falling = 13'd240 + {11'd0, frame} * 13'd1008 + {7'd0, v} * 13'd28 + {8'd0, u};
    wire [12:0] resting = {3'd0, v, u[3:0]};
    wire [12:0] address = !valid ? 13'd0 : parachute ? falling : resting;

    logic [5:0] index;
    logic valid_q;
    always_ff @(posedge clk) begin
        index <= pixels[address];
        valid_q <= valid;
    end
    assign opaque = valid_q && index != 6'd0;
    assign color = palette[index];
endmodule
