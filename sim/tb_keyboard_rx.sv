// Checks PS/2 framing, filtering and recovery. Owner: Korn.
`timescale 1ns / 1ps
module tb_keyboard_rx;
    reg clk = 0, reset = 1;
    reg ps2_clk = 1, ps2_data = 1;
    wire [7:0] scan_code;
    wire scan_valid;
    integer valid_count = 0;

    keyboard_rx dut (.clk(clk), .reset(reset), .ps2_clk(ps2_clk), .ps2_data(ps2_data),
                     .scan_code(scan_code), .scan_valid(scan_valid));
    always #20 clk = !clk;

    always @(posedge clk) if (scan_valid) valid_count <= valid_count + 1;

    task automatic send_frame(input [7:0] value, input parity_ok, input stop_ok);
        reg [10:0] bits;
        begin
            bits = {stop_ok, parity_ok ? ~^value : ^value, value, 1'b0};
            for (integer n = 0; n < 11; n = n + 1) begin
                ps2_data = bits[n];
                #2000 ps2_clk = 0;
                #2000 ps2_clk = 1;
            end
            ps2_data = 1;
            #4000;
        end
    endtask

    task automatic check_count(input integer want, input [255:0] label);
        begin
            if (valid_count != want)
                $fatal(1, "%0s: valid_count=%0d expected=%0d", label, valid_count, want);
        end
    endtask

    initial begin
        repeat (5) @(negedge clk);
        reset = 0;

        send_frame(8'h1C, 1, 1);
        check_count(1, "valid byte");
        if (scan_code !== 8'h1C) $fatal(1, "scan_code=%h expected 1c", scan_code);

        send_frame(8'h32, 0, 1);
        check_count(1, "bad parity must be dropped");
        send_frame(8'h21, 1, 0);
        check_count(1, "bad stop must be dropped");

        // A pulse shorter than the eight-sample filter must not form a clock edge.
        ps2_data = 0;
        #80 ps2_clk = 0;
        #80 ps2_clk = 1;
        #2000;
        check_count(1, "short clock glitch must be ignored");

        // Send a truncated frame, wait beyond the 2 ms watchdog, then recover.
        ps2_data = 0;
        #2000 ps2_clk = 0;
        #2000 ps2_clk = 1;
        repeat (51000) @(posedge clk);
        send_frame(8'h23, 1, 1);
        check_count(2, "receiver recovers after incomplete frame");
        if (scan_code !== 8'h23) $fatal(1, "recovery scan_code=%h expected 23", scan_code);

        $display("PASS: PS/2 byte, parity, stop, glitch filter and timeout recovery");
        $finish;
    end
endmodule
