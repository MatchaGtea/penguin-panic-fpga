// Background picture of the chosen map, from block ROM.  Owner: lead.
// Data: tools/art_convert.py -> mem/bg.mem, mem/bg_pal.mem.
// Each picture is the browser stage (660 x 350) at half size, 6 bits per
// pixel with its own 63-colour palette.
module arena_art (
    input  wire        clk,
    input  wire [1:0]  map_id,
    input  wire [8:0]  scene_x,         // 0..329 (world x / 4)
    input  wire [7:0]  scene_y,         // 0..174 (world y / 4)
    output wire [11:0] color            // valid ONE clock after the address
);
    // address = map * 57750 + y * 330 + x
    (* rom_style = "block" *) logic [5:0] image [0:173249];
    logic [11:0] palette [0:255];
    initial $readmemh("bg.mem", image);
    initial $readmemh("bg_pal.mem", palette);

    wire [1:0]  map = map_id == 2'd3 ? 2'd0 : map_id;
    wire [17:0] base = map == 2'd1 ? 18'd57750 : map == 2'd2 ? 18'd115500 : 18'd0;
    wire [17:0] address = base + {10'd0, scene_y} * 18'd330 + {9'd0, scene_x};

    logic [5:0] index;
    logic [1:0] map_q;
    always_ff @(posedge clk) begin
        index <= image[address];
        map_q <= map;
    end
    assign color = palette[{map_q, index}];
endmodule
