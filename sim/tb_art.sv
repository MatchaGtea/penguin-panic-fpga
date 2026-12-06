// Sanity checks of the picture ROMs.  Owner: lead.
// Run tools/art_convert.py first if mem/*.mem are missing.
`timescale 1ns / 1ps
module tb_art;
    reg clk = 0;
    always #20 clk = !clk;

    reg [1:0] a_class = 0, b_class = 1;
    reg a_p2 = 0, b_p2 = 1;
    reg [2:0] a_pose = 0, a_frame = 0, b_pose = 0, b_frame = 0;
    reg [4:0] a_u = 0, a_v = 0, b_u = 0, b_v = 0;
    wire a_opaque, b_opaque;
    wire [11:0] a_color, b_color;
    sprite_art sprites (.*);

    reg is_weapon = 0, is_p2 = 0;
    reg [2:0] index = 0;
    reg [4:0] x = 0, y = 0;
    wire hud_opaque;
    wire [11:0] hud_color;
    hud_art hud (.clk(clk), .is_weapon(is_weapon), .index(index), .is_p2(is_p2),
                 .x(x), .y(y), .opaque(hud_opaque), .color(hud_color));

    reg [1:0] kind = 0, which = 0;
    reg [7:0] mx = 0, my = 0;
    wire menu_opaque;
    wire [11:0] menu_color;
    reg [7:0] bgx = 0, bgy = 0;
    wire [11:0] bg_color;
    reg [11:0] backdrop;
    menu_art menu (.clk(clk), .kind(kind), .index(which), .x(mx), .y(my),
                   .opaque(menu_opaque), .color(menu_color),
                   .bg_x(bgx), .bg_y(bgy), .bg_color(bg_color));

    integer pixels_a, pixels_b, differing;
    reg [11:0] first [0:1023];

    initial begin
        // Every pose of both players: the corner is clear, the body is not.
        for (int pose = 0; pose < 8; pose++) begin
            a_pose = pose; b_pose = pose;
            pixels_a = 0; pixels_b = 0;
            for (int n = 0; n < 1024; n++) begin
                @(negedge clk);
                a_u = n[4:0]; a_v = n[9:5]; b_u = n[4:0]; b_v = n[9:5];
                @(negedge clk);
                if (a_opaque) pixels_a++;
                if (b_opaque) pixels_b++;
                if (n == 0 && (a_opaque || b_opaque)) $fatal(1, "pose %0d corner not clear", pose);
            end
            if (pixels_a < 80 || pixels_b < 80 || pixels_a > 700 || pixels_b > 700)
                $fatal(1, "pose %0d: %0d / %0d opaque pixels", pose, pixels_a, pixels_b);
        end

        // P1 and P2 colours of the same class must differ.
        a_class = 0; b_class = 0; a_pose = 0; b_pose = 0; differing = 0;
        for (int n = 0; n < 1024; n++) begin
            @(negedge clk);
            a_u = n[4:0]; a_v = n[9:5]; b_u = n[4:0]; b_v = n[9:5];
            @(negedge clk);
            if (a_opaque && b_opaque && a_color !== b_color) differing++;
        end
        if (differing < 20) $fatal(1, "P1 and P2 look the same");

        // Outside a picture nothing is drawn.
        @(negedge clk) is_weapon = 1; index = 7; x = 3; y = 3;
        @(negedge clk) if (hud_opaque) $fatal(1, "weapon 7 does not exist");
        index = 0; x = 25;
        @(negedge clk) if (hud_opaque) $fatal(1, "outside the weapon icon");
        kind = 0; mx = 90; my = 10;
        @(negedge clk) if (menu_opaque) $fatal(1, "outside the thumbnail");
        mx = 40; my = 30;
        @(negedge clk) if (!menu_opaque) $fatal(1, "thumbnail centre is clear");
        kind = 2; mx = 0; my = 0;
        @(negedge clk) if (menu_opaque) $fatal(1, "logo corner should be clear");

        // The backdrop port shows the kind 3 picture, and keeps showing it
        // while the first port reads the logo.
        for (int n = 0; n < 19200; n += 263) begin   // includes the last pixel
            kind = 3; mx = n % 160; my = n / 160; bgx = mx; bgy = my;
            @(negedge clk);
            if ($isunknown(bg_color) || bg_color !== menu_color)
                $fatal(1, "backdrop pixel %0d: %h, kind 3 gives %h", n, bg_color, menu_color);
            backdrop = bg_color;
            kind = 2; mx = 94; my = 66;
            @(negedge clk);
            if (bg_color !== backdrop) $fatal(1, "logo read disturbed the backdrop");
        end

        $display("PASS: sprite, HUD and menu ROMs");
        $finish;
    end
endmodule
