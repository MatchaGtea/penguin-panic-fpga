// Penguin sprite frames, two independent read ports (one per player) on one
// block ROM, so the penguins may overlap.  Owner: lead; used by arena_video.
// Data: tools/art_convert.py -> mem/sprite.mem, mem/sprite_pal.mem.
//
//   pose  0 idle(4)  1 run(6)  2 jump(2)  3 fall(2)  4 slide(3)  5 dash(3)
//         6 double_jump(4)  7 hurt(3)          (number of frames in brackets)
//   u, v  pixel inside the 32 x 32 frame (the penguin faces right)
// opaque / color are valid ONE clock after the inputs.
module sprite_art (
    input  wire        clk,
    input  wire [1:0]  a_class,
    input  wire        a_p2,
    input  wire [2:0]  a_pose, a_frame,
    input  wire [4:0]  a_u, a_v,
    output wire        a_opaque,
    output wire [11:0] a_color,
    input  wire [1:0]  b_class,
    input  wire        b_p2,
    input  wire [2:0]  b_pose, b_frame,
    input  wire [4:0]  b_u, b_v,
    output wire        b_opaque,
    output wire [11:0] b_color
);
    // address = (set * 27 + first frame of the pose + frame) * 1024 + v*32 + u
    (* rom_style = "block" *) logic [5:0] pixels [0:165887];
    logic [11:0] palette [0:63];
    initial $readmemh("sprite.mem", pixels);
    initial $readmemh("sprite_pal.mem", palette);

    function automatic [7:0] frame_number(
        input [1:0] class_id, input p2, input [2:0] pose, input [2:0] frame
    );
        logic [4:0] first;
        logic [2:0] count;
        logic [2:0] set;
        case (pose)
            3'd0:    begin first = 5'd0;  count = 3'd4; end
            3'd1:    begin first = 5'd4;  count = 3'd6; end
            3'd2:    begin first = 5'd10; count = 3'd2; end
            3'd3:    begin first = 5'd12; count = 3'd2; end
            3'd4:    begin first = 5'd14; count = 3'd3; end
            3'd5:    begin first = 5'd17; count = 3'd3; end
            3'd6:    begin first = 5'd20; count = 3'd4; end
            default: begin first = 5'd24; count = 3'd3; end
        endcase
        set = {class_id == 2'd3 ? 2'd0 : class_id, p2};
        frame_number = {5'd0, set} * 8'd27 + {3'd0, first} +
                       {5'd0, frame < count ? frame : 3'd0};
    endfunction

    wire [17:0] a_address = {frame_number(a_class, a_p2, a_pose, a_frame), a_v, a_u};
    wire [17:0] b_address = {frame_number(b_class, b_p2, b_pose, b_frame), b_v, b_u};

    logic [5:0] a_index, b_index;
    always_ff @(posedge clk) a_index <= pixels[a_address];
    always_ff @(posedge clk) b_index <= pixels[b_address];

    assign a_opaque = a_index != 6'd0;
    assign a_color = palette[a_index];
    assign b_opaque = b_index != 6'd0;
    assign b_color = palette[b_index];
endmodule
