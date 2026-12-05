// Small pictures for the HUD.  Owner: lead; used by hud_video and menu_video.
// Data: tools/art_convert.py -> mem/hud.mem, mem/hud_pal.mem.
//   is_weapon = 0 : portrait 28 x 28, index = class, is_p2 = coral version
//   is_weapon = 1 : weapon 22 x 12, index = weapon id 0..6 (points right)
// opaque / color are valid ONE clock after the inputs.
module hud_art (
    input  wire        clk,
    input  wire        is_weapon,
    input  wire [2:0]  index,
    input  wire        is_p2,
    input  wire [4:0]  x, y,            // inside the picture, top-left = 0,0
    output wire        opaque,
    output wire [11:0] color
);
    // portraits: (class * 2 + p2) * 784 + y * 28 + x
    // weapons  : 4704 + weapon * 264 + y * 22 + x
    logic [5:0]  pixels [0:6551];
    logic [11:0] palette [0:63];
    initial $readmemh("hud.mem", pixels);
    initial $readmemh("hud_pal.mem", palette);

    wire valid = is_weapon ? (index <= 3'd6 && x < 5'd22 && y < 5'd12)
                           : (index <= 3'd2 && x < 5'd28 && y < 5'd28);
    wire [12:0] weapon_address = 13'd4704 + {10'd0, index} * 13'd264 +
                                 {8'd0, y} * 13'd22 + {8'd0, x};
    wire [12:0] portrait_address = {9'd0, index, is_p2} * 13'd784 +
                                   {8'd0, y} * 13'd28 + {8'd0, x};
    wire [12:0] address = !valid ? 13'd0 : is_weapon ? weapon_address : portrait_address;

    logic [5:0] value;
    logic valid_q;
    always_ff @(posedge clk) begin
        value <= pixels[address];
        valid_q <= valid;
    end
    assign opaque = valid_q && value != 6'd0;
    assign color = palette[value];
endmodule
