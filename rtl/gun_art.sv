// Guns held by the penguins, 22 x 12, two read ports (one per player).
// Owner: lead; used by arena_video.  Data: mem/gun.mem, mem/gun_pal.mem.
//   weapon 0..6, recoil = 1 for the kicked-back frame, u 0..21, v 0..11
//   (the gun points right).  Outputs are valid ONE clock after the inputs.
module gun_art (
    input  wire        clk,
    input  wire [2:0]  a_weapon,
    input  wire        a_recoil,
    input  wire [4:0]  a_u,
    input  wire [3:0]  a_v,
    output wire        a_opaque,
    output wire [11:0] a_color,
    input  wire [2:0]  b_weapon,
    input  wire        b_recoil,
    input  wire [4:0]  b_u,
    input  wire [3:0]  b_v,
    output wire        b_opaque,
    output wire [11:0] b_color
);
    // address = (weapon * 2 + recoil) * 264 + v * 22 + u
    logic [5:0]  pixels [0:3695];
    logic [11:0] palette [0:63];
    initial $readmemh("gun.mem", pixels);
    initial $readmemh("gun_pal.mem", palette);

    function automatic inside_gun(input [2:0] weapon, input [4:0] u, input [3:0] v);
        inside_gun = weapon <= 3'd6 && u < 5'd22 && v < 4'd12;
    endfunction
    function automatic [11:0] address_of(
        input [2:0] weapon, input recoil, input [4:0] u, input [3:0] v
    );
        address_of = {8'd0, weapon, recoil} * 12'd264 + {8'd0, v} * 12'd22 + {7'd0, u};
    endfunction

    wire a_valid = inside_gun(a_weapon, a_u, a_v), b_valid = inside_gun(b_weapon, b_u, b_v);
    wire [11:0] a_address = a_valid ? address_of(a_weapon, a_recoil, a_u, a_v) : 12'd0;
    wire [11:0] b_address = b_valid ? address_of(b_weapon, b_recoil, b_u, b_v) : 12'd0;

    logic [5:0] a_index, b_index;
    logic a_valid_q, b_valid_q;
    always_ff @(posedge clk) begin
        a_index <= pixels[a_address];
        a_valid_q <= a_valid;
    end
    always_ff @(posedge clk) begin
        b_index <= pixels[b_address];
        b_valid_q <= b_valid;
    end

    assign a_opaque = a_valid_q && a_index != 6'd0;
    assign a_color = palette[a_index];
    assign b_opaque = b_valid_q && b_index != 6'd0;
    assign b_color = palette[b_index];
endmodule
