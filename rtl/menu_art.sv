// Pictures for the menu screens.  OWNER: Akarawit (used by menu_video).
// >>> STUB: flat colours. Replace the inside with block ROM; keep the ports. <<<
// Sizes are in 320 x 240 pixels (one of them = 2 x 2 VGA pixels).
//   kind 0 : map thumbnail  80 x 60,  index = map   (stages/thumb-*.png, halved)
//   kind 1 : big portrait   64 x 64,  index = class (ui/portrait-big-*.png)
//   kind 2 : logo          188 x 132, index = 0     (stages/logo.png)
//   kind 3 : title backdrop 160 x 120, index = 0    (stages/title-bg.png, halved;
//            menu_video draws each of its pixels 4 x 4 on VGA)
// All source files are under art/source/.
// opaque / color are valid ONE clock after the inputs.
module menu_art (
    input  wire        clk,
    input  wire [1:0]  kind,
    input  wire [1:0]  index,
    input  wire [7:0]  x, y,
    output logic       opaque,
    output logic [11:0] color
);
    always_ff @(posedge clk) begin
        case (kind)
            2'd0: begin opaque <= x < 8'd80  && y < 8'd60;  color <= 12'h79b; end
            2'd1: begin opaque <= x < 8'd64  && y < 8'd64;  color <= 12'h357; end
            2'd2: begin opaque <= x < 8'd188 && y < 8'd132; color <= 12'hdef; end
            default: begin opaque <= x < 8'd160 && y < 8'd120; color <= 12'h123; end
        endcase
    end
endmodule
