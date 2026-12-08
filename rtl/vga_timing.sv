// 640x480 VGA counters, 800 x 525 total at 25.2 MHz = 60.0 Hz. Owner: lead.
module vga_timing (
    input  wire        clk,
    output logic [9:0] h = 10'd0,
    output logic [9:0] v = 10'd0,
    output wire        blank,
    output wire        hsync_n,
    output wire        vsync_n,
    output wire        tick       // one clock per frame, first line below picture
);
    always_ff @(posedge clk) begin
        if (h == 10'd799) begin
            h <= 10'd0;
            v <= (v == 10'd524) ? 10'd0 : v + 10'd1;
        end else begin
            h <= h + 10'd1;
        end
    end

    assign blank   = h >= 10'd640 || v >= 10'd480;
    assign hsync_n = !(h >= 10'd656 && h < 10'd752);
    assign vsync_n = !(v >= 10'd490 && v < 10'd492);
    assign tick    = h == 10'd0 && v == 10'd480;
endmodule
