// Pictures for the menu screens.  Owner: lead; used by menu_video.
// Data: tools/art_convert.py -> mem/menu.mem, mem/menu_pal.mem.
// Sizes are in 320 x 240 pixels (one of them = 2 x 2 VGA pixels).
//   kind 0 : map thumbnail  80 x 60,  index = map
//   kind 1 : big portrait   64 x 64,  index = class
//   kind 2 : logo          188 x 132, index = 0   (has transparent pixels)
//   kind 3 : title backdrop 160 x 120, index = 0  (draw each of its pixels
//            4 x 4 on VGA)
// opaque / color are valid ONE clock after the inputs.
//
// bg_x, bg_y -> bg_color is a second read port for the title backdrop only
// (same picture as kind 3, no transparent pixels), so the logo can be read
// from the first port at the same time.  Valid ONE clock after the inputs,
// for bg_x < 160 and bg_y < 120.
module menu_art (
    input  wire        clk,
    input  wire [1:0]  kind,
    input  wire [1:0]  index,
    input  wire [7:0]  x, y,
    output wire        opaque,
    output wire [11:0] color,
    input  wire [7:0]  bg_x, bg_y,
    output wire [11:0] bg_color
);
    // 0: thumbnails   14400: portraits   26688: logo   51504: title
    (* rom_style = "block" *) logic [5:0] pixels [0:70703];
    logic [11:0] palette [0:511];       // picture number * 64 + value
    initial $readmemh("menu.mem", pixels);
    initial $readmemh("menu_pal.mem", palette);

    wire [1:0] pick = index == 2'd3 ? 2'd0 : index;
    logic valid;
    logic [16:0] address;
    logic [2:0] picture;
    always_comb begin
        case (kind)
            2'd0: begin
                valid = x < 8'd80 && y < 8'd60;
                address = {15'd0, pick} * 17'd4800 + {9'd0, y} * 17'd80 + {9'd0, x};
                picture = {1'b0, pick};
            end
            2'd1: begin
                valid = x < 8'd64 && y < 8'd64;
                address = 17'd14400 + {15'd0, pick} * 17'd4096 + {9'd0, y} * 17'd64 + {9'd0, x};
                picture = 3'd3 + {1'b0, pick};
            end
            2'd2: begin
                valid = x < 8'd188 && y < 8'd132;
                address = 17'd26688 + {9'd0, y} * 17'd188 + {9'd0, x};
                picture = 3'd6;
            end
            default: begin
                valid = x < 8'd160 && y < 8'd120;
                address = 17'd51504 + {9'd0, y} * 17'd160 + {9'd0, x};
                picture = 3'd7;
            end
        endcase
        if (!valid) address = 17'd0;
    end

    logic [5:0] value;
    logic [2:0] picture_q;
    logic valid_q;
    always_ff @(posedge clk) begin
        value <= pixels[address];
        picture_q <= picture;
        valid_q <= valid;
    end
    assign opaque = valid_q && value != 6'd0;
    assign color = palette[{picture_q, value}];

    // Backdrop port: block ROM has two read ports, so this costs no extra
    // block RAM.  Positions outside the picture (blanking) read address 0.
    wire [16:0] bg_address = bg_x < 8'd160 && bg_y < 8'd120 ?
        17'd51504 + {9'd0, bg_y} * 17'd160 + {9'd0, bg_x} : 17'd0;
    logic [5:0] bg_value;
    always_ff @(posedge clk) bg_value <= pixels[bg_address];
    assign bg_color = palette[{3'd7, bg_value}];
endmodule
