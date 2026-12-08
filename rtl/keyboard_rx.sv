// PS/2 receiver for the Nexys A7 USB-HID bridge (J5). Owner: lead.
// Frame: start(0), 8 data bits LSB first, odd parity, stop(1).
// Data is sampled on the falling edge of the (filtered) PS/2 clock.
module keyboard_rx (
    input  wire        clk,         // 25.2 MHz
    input  wire        reset,
    input  wire        ps2_clk,
    input  wire        ps2_data,
    output logic [7:0] scan_code,
    output logic       scan_valid   // one clock when scan_code is new
);
    (* ASYNC_REG = "TRUE" *) logic [1:0] clk_sync = 2'b11, data_sync = 2'b11;
    always_ff @(posedge clk) begin
        clk_sync  <= {clk_sync[0], ps2_clk};
        data_sync <= {data_sync[0], ps2_data};
    end

    // Glitch filter: the clock must be stable for 8 samples before it changes.
    logic [7:0] filter = 8'hFF;
    logic       clk_clean = 1'b1, clk_previous = 1'b1;
    always_ff @(posedge clk) begin
        filter <= {filter[6:0], clk_sync[1]};
        if (filter == 8'hFF)      clk_clean <= 1'b1;
        else if (filter == 8'h00) clk_clean <= 1'b0;
        clk_previous <= clk_clean;
    end
    wire falling = clk_previous && !clk_clean;

    logic [10:0] shift;
    logic [3:0]  count;
    logic [15:0] idle;              // abandons a broken frame after ~2 ms
    wire [10:0]  frame = {data_sync[1], shift[10:1]};

    always_ff @(posedge clk) begin
        scan_valid <= 1'b0;
        if (reset) begin
            shift <= '0;
            count <= '0;
            idle  <= '0;
            scan_code <= '0;
        end else if (falling) begin
            shift <= frame;
            idle  <= '0;
            if (count == 4'd10) begin
                count <= '0;
                // frame[0]=start, [8:1]=data, [9]=parity, [10]=stop
                if (!frame[0] && frame[10] && (^frame[9:1])) begin
                    scan_code  <= frame[8:1];
                    scan_valid <= 1'b1;
                end
            end else begin
                count <= count + 4'd1;
            end
        end else if (count != 4'd0) begin
            if (idle == 16'd50000) begin
                count <= '0;
                idle  <= '0;
            end else begin
                idle <= idle + 16'd1;
            end
        end
    end
endmodule
