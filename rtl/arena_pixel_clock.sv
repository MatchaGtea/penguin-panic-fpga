// 100 MHz board clock -> 25.2 MHz pixel clock. Owner: lead.
// Every register in the design runs on pixel_clock.
// 25.2 MHz gives 60.0 Hz (VGA wants 25.175 MHz); 25.000 MHz gave 59.5 Hz,
// which some VGA-to-HDMI adapters reject. VCO = 100 * 31.5 / 5 = 630 MHz.

module arena_pixel_clock(input wire clock100, output wire pixel_clock, locked);
`ifdef SYNTHESIS
    wire feedback, feedback_buffered, pixel_unbuffered;
    MMCME2_BASE #(
        .CLKIN1_PERIOD(10.0), .CLKFBOUT_MULT_F(31.5),
        .DIVCLK_DIVIDE(5), .CLKOUT0_DIVIDE_F(25.0)
    ) mmcm (
        .CLKIN1(clock100), .CLKFBIN(feedback_buffered), .CLKFBOUT(feedback),
        .CLKOUT0(pixel_unbuffered), .LOCKED(locked), .PWRDWN(1'b0), .RST(1'b0)
    );
    BUFG feedback_buf (.I(feedback), .O(feedback_buffered));
    BUFG pixel_buf (.I(pixel_unbuffered), .O(pixel_clock));
`else
    // 25 MHz behavioural replacement for simulation without Vivado libraries.
    logic [1:0] div = 0;
    always @(posedge clock100) div <= div + 1'b1;
    assign pixel_clock = div[1];
    assign locked = 1'b1;
`endif
endmodule
