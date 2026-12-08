// VGA timing check. Owner after hand-off: Korn (extend freely).
`timescale 1ns / 1ps
module tb_vga_timing;
    reg clk = 0;
    wire [9:0] h, v;
    wire blank, hsync_n, vsync_n, tick;
    vga_timing dut (.clk(clk), .h(h), .v(v), .blank(blank),
                    .hsync_n(hsync_n), .vsync_n(vsync_n), .tick(tick));
    always #20 clk = !clk;          // 25 MHz

    integer visible = 0, hs = 0, vs = 0, ticks = 0;
    integer line_start = 0, frame_start = 0;
    initial begin
        for (int n = 0; n < 800 * 525; n++) begin
            @(negedge clk);
            if (!blank)   visible++;
            if (!hsync_n) hs++;
            if (!vsync_n) vs++;
            if (tick)     ticks++;
            if (h == 0 && v == 0) frame_start++;
            if (v == 17 && h == 656 && !hsync_n) line_start++;
            if ((h == 655 || h == 752) && v == 17 && hsync_n !== 1'b1)
                $fatal(1, "hsync boundary wrong at h=%0d", h);
            if ((v == 489 || v == 492) && h == 0 && vsync_n !== 1'b1)
                $fatal(1, "vsync boundary wrong at v=%0d", v);
            if ((v == 490 || v == 491) && h == 0 && vsync_n !== 1'b0)
                $fatal(1, "vsync pulse missing at v=%0d", v);
        end
        if (visible != 640 * 480) $fatal(1, "visible pixels %0d", visible);
        if (hs != 96 * 525)       $fatal(1, "hsync clocks %0d", hs);
        if (vs != 2 * 800)        $fatal(1, "vsync clocks %0d", vs);
        if (ticks != 1)           $fatal(1, "ticks per frame %0d", ticks);
        if (frame_start != 1 || line_start != 1)
            $fatal(1, "counter origin not observed: frame=%0d line=%0d", frame_start, line_start);
        $display("PASS: 640x480 visible, 800x525 total, one tick per frame");
        $finish;
    end
endmodule
