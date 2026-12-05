// Background picture of the chosen map.  OWNER: Akarawit.
// >>> STUB: a colour gradient. Replace with block-ROM art. <<<
// See docs/tasks/03-akarawit.md.  This module is used only by arena_video,
// so its ports may be changed freely by its owner.
module arena_art (
    input  wire        clk,
    input  wire [1:0]  map_id,
    input  wire [8:0]  scene_x,         // 0..319 (world x / 2)
    input  wire [7:0]  scene_y,         // 0..239 (world y / 2)
    output logic [11:0] color           // valid ONE clock after the address
);
    always_ff @(posedge clk) begin
        if (scene_y >= 8'd220)      color <= 12'h025;      // sea
        else if (scene_y >= 8'd150) color <= 12'h248;
        else if (scene_y >= 8'd80)  color <= 12'h37a;
        else                        color <= 12'h138;
    end
endmodule
