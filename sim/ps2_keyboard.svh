// Tasks that behave like the USB-HID bridge. `include inside a testbench that
// declares:  reg ps2_clk = 1, ps2_data = 1;
task automatic ps2_byte(input [7:0] value);
    reg [10:0] frame;
    begin
        frame = {1'b1, ~^value, value, 1'b0};   // stop, odd parity, data, start
        for (int n = 0; n < 11; n++) begin
            ps2_data = frame[n];
            #2000 ps2_clk = 1'b0;
            #2000 ps2_clk = 1'b1;
        end
        ps2_data = 1'b1;
        #4000;
    end
endtask

// code[8] = 1 for extended keys (arrows)
task automatic ps2_press(input [8:0] code);
    begin
        if (code[8]) ps2_byte(8'hE0);
        ps2_byte(code[7:0]);
    end
endtask

task automatic ps2_release(input [8:0] code);
    begin
        if (code[8]) ps2_byte(8'hE0);
        ps2_byte(8'hF0);
        ps2_byte(code[7:0]);
    end
endtask
