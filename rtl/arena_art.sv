// Background picture of the chosen map.  OWNER: Akarawit.
// >>> STUB: a colour gradient. Replace with block-ROM art. <<<
// See docs/tasks/03-akarawit.md.  This module is used only by arena_video,
// so its ports may be changed freely by its owner.
module arena_art (
    input  wire        clk,
    input  wire [1:0]  map_id,
    input  wire [8:0]  scene_x,         // 0..329 (world x / 4)
    input  wire [7:0]  scene_y,         // 0..174 (world y / 4)
    output logic [11:0] color           // valid ONE clock after the address
);
    // The stage background colours of the browser game, darker lower down.
    always_ff @(posedge clk) begin
        case (map_id)
            2'd1:    color <= scene_y >= 8'd100 ? 12'h567 : 12'h689;
            2'd2:    color <= scene_y >= 8'd100 ? 12'h123 : 12'h024;
            default: color <= scene_y >= 8'd100 ? 12'h689 : 12'h79b;
        endcase
    end
endmodule
