// Small pictures for the HUD.  OWNER: Akarawit (used by Pinyapad's hud_video).
// >>> STUB: flat colours. Replace the inside with block ROM; keep the ports. <<<
//   is_weapon = 0 : portrait 28 x 28, index = class, is_p2 = coral version
//                   (art/source/sprites/portrait-<class>-p1|p2.png)
//   is_weapon = 1 : weapon 22 x 12, index = weapon id 0..6
//                   (art/source/weapons/*.png, first frame)
// opaque / color are valid ONE clock after the inputs.
module hud_art (
    input  wire        clk,
    input  wire        is_weapon,
    input  wire [2:0]  index,
    input  wire        is_p2,
    input  wire [4:0]  x, y,            // inside the picture, top-left = 0,0
    output logic       opaque,
    output logic [11:0] color
);
    always_ff @(posedge clk) begin
        opaque <= is_weapon ? (x < 5'd22 && y < 5'd12) : (x < 5'd28 && y < 5'd28);
        color <= is_weapon ? 12'hccd : is_p2 ? 12'hf75 : 12'h2de;
    end
endmodule
