module arena_video (
    input wire clk,
    input wire [9:0] h, v,
    input wire signed [11:0] p1x, p1y, cpu_x, cpu_y,
    input wire p1_right, cpu_right, p1_hurt, cpu_hurt, p1_visible, cpu_visible,
    input wire signed [11:0] camera_x, camera_y,
    input wire [8:0] camera_span,
    input wire [95:0] shot_x, shot_y,
    input wire [7:0] shot_visible, shot_flash,
    input wire [23:0] shot_kind,
    input wire [2:0] p1_weapon, crate_type,
    input wire [4:0] p1_ammo,
    input wire crate_visible, crate_falling,
    input wire [9:0] crate_x, crate_y,
    input wire [1:0] p1_lives, cpu_lives,
    output logic [11:0] rgb
);
    // Delay the foreground coordinates to match the synchronous scene ROM.
    wire signed [11:0] offset_x = $signed({2'b00,h}) - 12'sd320;
    wire signed [11:0] offset_y = $signed({2'b00,v}) - 12'sd240;
    wire signed [21:0] scaled_x = offset_x * $signed({1'b0,camera_span});
    wire signed [21:0] scaled_y = offset_y * $signed({1'b0,camera_span});
    wire signed [11:0] world_x = camera_x + (scaled_x >>> 8);
    wire signed [11:0] world_y = camera_y + (scaled_y >>> 8);
    wire [8:0] scene_x = world_x < 0 ? 9'd0 : world_x >= 640 ? 9'd319 : world_x[9:1];
    wire [7:0] scene_y = world_y < 0 ? 8'd0 : world_y >= 480 ? 8'd239 : world_y[8:1];
    wire [16:0] scene_address = {1'b0,scene_y,8'b0} + {3'b0,scene_y,6'b0} + {8'b0,scene_x};
    wire [11:0] scene_color;
    logic signed [11:0] sx, sy, px, py;
    always @(posedge clk) begin
        sx <= $signed({2'b00,h});
        sy <= $signed({2'b00,v});
        px <= world_x;
        py <= world_y;
    end
    arena_arctic_scene backdrop (.clk(clk), .address(scene_address), .color(scene_color));

    wire in_hud = sy < 40;
    wire signed [11:0] cx = $signed({2'b0,crate_x}), cy = $signed({2'b0,crate_y});
    wire signed [11:0] crate_dx = px - cx, crate_dy = py - cy;
    wire [11:0] crate_color, p1_color, cpu_color;
    wire crate_pixel, p1_pixel, cpu_pixel;
    wire signed [11:0] p1_dx = in_hud ? (sx-12'sd10) <<< 1 : px-p1x;
    wire signed [11:0] p1_dy = in_hud ? (sy-12'sd9) <<< 1 : py-p1y;
    wire signed [11:0] cpu_dx = in_hud ? (sx-12'sd614) <<< 1 : px-cpu_x;
    wire signed [11:0] cpu_dy = in_hud ? (sy-12'sd9) <<< 1 : py-cpu_y;
    wire [5:0] p1_col = (in_hud || p1_right) ? p1_dx[5:0] : 6'd31-p1_dx[5:0];
    wire [5:0] cpu_col = (!in_hud && cpu_right) ? cpu_dx[5:0] : 6'd31-cpu_dx[5:0];
    wire p1_mask = p1_dx >= 0 && p1_dx < 32 && p1_dy >= 0 && p1_dy < 40 && p1_pixel;
    wire cpu_mask = cpu_dx >= 0 && cpu_dx < 32 && cpu_dy >= 0 && cpu_dy < 40 && cpu_pixel;
    arena_penguin player_art (.cool(1'b1), .x(p1_col), .y(p1_dy[5:0]), .opaque(p1_pixel), .color(p1_color));
    arena_penguin cpu_art (.cool(1'b0), .x(cpu_col), .y(cpu_dy[5:0]), .opaque(cpu_pixel), .color(cpu_color));
    arena_ice_crate supply_art (.x(crate_dx[5:0]), .y(crate_dy[5:0]), .opaque(crate_pixel), .color(crate_color));

    function automatic [11:0] gun_color(input [2:0] gun);
        case (gun)
            1: gun_color = 12'h5f8;
            2: gun_color = 12'hfa3;
            3: gun_color = 12'h5df;
            4: gun_color = 12'he8f;
            5: gun_color = 12'hfe6;
            6: gun_color = 12'hf75;
            default: gun_color = 12'hffd;
        endcase
    endfunction

    function automatic inside_box(
        input signed [11:0] ax, ay, x0, y0, w, height
    );
        inside_box = ax >= x0 && ax < x0 + w && ay >= y0 && ay < y0 + height;
    endfunction

    function automatic screen_box(input signed [11:0] ax, ay, x0, y0, w, height);
        screen_box = ax >= x0 && ax < x0+w && ay >= y0 && ay < y0+height;
    endfunction

    function automatic [11:0] blaster(
        input signed [11:0] ax, ay, x0, y0, input rightward, input [11:0] accent, prior
    );
        logic signed [11:0] left_edge;
        begin
            left_edge = x0 + (rightward ? 12'sd23 : -12'sd2);
            blaster = prior;
            if (inside_box(ax,ay,left_edge,y0+17,11,6)) blaster = 12'h013;
            if (inside_box(ax,ay,left_edge+1,y0+18,9,3)) blaster = 12'h8bd;
            if (inside_box(ax,ay,left_edge+(rightward ? 8 : 1),y0+18,2,3)) blaster = accent;
        end
    endfunction

    function automatic heart(input signed [11:0] ax, ay, x0);
        logic signed [11:0] dx;
        begin
            dx = ax - x0;
            heart = screen_box(ax,ay,x0, 16, 16, 13) &&
                    ((ay < 20 && dx > 0 && dx < 15 && dx != 7 && dx != 8) ||
                     (ay >= 20 && dx >= ay - 20 && dx <= 15 - (ay - 20)));
        end
    endfunction

    always @* begin
        rgb = scene_color;
        if (crate_visible) begin
            if (crate_falling && (inside_box(px,py,cx-2,cy-9,24,3) ||
                                  inside_box(px,py,cx+2,cy-6,2,6) || inside_box(px,py,cx+16,cy-6,2,6)))
                rgb = 12'hcff;
            if (crate_pixel && inside_box(px,py,cx,cy,20,20)) rgb = crate_color;
            if (inside_box(px,py,cx+8,cy+5,4,10) || inside_box(px,py,cx+5,cy+8,10,4))
                rgb = gun_color(crate_type);
        end
        if (!in_hud && p1_visible && p1_mask) rgb = p1_hurt ? 12'hffd : p1_color;
        if (!in_hud && cpu_visible && cpu_mask) rgb = cpu_hurt ? 12'hffd : cpu_color;
        if (p1_visible) rgb = blaster(px,py,p1x, p1y, p1_right, gun_color(p1_weapon), rgb);
        if (cpu_visible) rgb = blaster(px,py,cpu_x, cpu_y, cpu_right, 12'hfb9, rgb);
        for (integer slot = 0; slot < 8; slot = slot + 1) begin : bullets
            logic signed [11:0] bx, by;
            logic [2:0] kind;
            bx = $signed(shot_x[slot*12 +: 12]);
            by = $signed(shot_y[slot*12 +: 12]);
            kind = shot_kind[slot*3 +: 3];
            if (shot_visible[slot] && inside_box(px,py,bx-3,by-1,
                kind == 3 ? 17 : kind == 5 ? 12 : kind == 6 ? 4 : 8,
                kind == 2 ? 5 : kind == 6 ? 2 : 3))
                rgb = gun_color(kind);
            if (shot_flash[slot] && (inside_box(px,py,bx-3,by-3,7,7) ||
                                     inside_box(px,py,bx-6,by-1,13,3)))
                rgb = 12'hffc;
        end

        if (in_hud) begin
            rgb = sy >= 38 ? 12'h47a : 12'h013;
            if (p1_mask) rgb = p1_color;
            if (cpu_mask) rgb = cpu_color;
            for (integer i = 0; i < 3; i = i + 1) begin
                if (heart(sx,sy,36 + i*21)) rgb = i < p1_lives ? 12'h2de : 12'h235;
                if (heart(sx,sy,588 - i*21)) rgb = i < cpu_lives ? 12'hf75 : 12'h235;
            end
            if (screen_box(sx,sy,312, 12, 16, 6)) rgb = gun_color(p1_weapon);
            for (integer i = 0; i < 24; i = i + 1)
                if (i < p1_ammo && screen_box(sx,sy,260+i*5, 23, 3, 5)) rgb = gun_color(p1_weapon);
        end
        if (p1_lives == 0 || cpu_lives == 0) begin
            if (screen_box(sx,sy,200, 198, 240, 8) || screen_box(sx,sy,200, 240, 240, 8))
                rgb = p1_lives == cpu_lives ? 12'hbbc :
                      p1_lives == 0 ? 12'hf75 : 12'h2de;
        end
    end
endmodule
