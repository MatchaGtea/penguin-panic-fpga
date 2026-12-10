// Runs the whole design and saves one screen picture.  Used by
// `python3 sim/run.py frame` - see run.py for the options.  Owner: lead.
// To be fast, it jumps the VGA counters instead of drawing skipped frames.
`timescale 1ns / 1ps
module frame_dump;
    reg CLK100MHZ = 0;
    reg ps2_clk = 1, ps2_data = 1;
    wire [3:0] VGA_R, VGA_G, VGA_B;
    wire VGA_HS, VGA_VS;
    wire [15:0] LED;

    arena_top dut (
        .CLK100MHZ(CLK100MHZ), .SW(2'b00), .PS2_CLK(ps2_clk), .PS2_DATA(ps2_data),
        .VGA_R(VGA_R), .VGA_G(VGA_G), .VGA_B(VGA_B), .VGA_HS(VGA_HS), .VGA_VS(VGA_VS),
        .LED(LED)
    );
    always #5 CLK100MHZ = !CLK100MHZ;

    `include "../sim/ps2_keyboard.svh"

    task skip_frame;
        begin
            @(negedge dut.pixel_clock);
            dut.timing.v = 10'd479;
            dut.timing.h = 10'd797;
            repeat (8) @(negedge dut.pixel_clock);
        end
    endtask

    integer frames, code, fd, forced, count;
    reg [8:0] key;
    reg [1023:0] path;
    reg [8*16-1:0] pattern;

    initial begin
        if (!$value$plusargs("FRAMES=%d", frames)) frames = 30;
        if (!$value$plusargs("OUT=%s", path)) $fatal(1, "missing +OUT");
        if ($value$plusargs("MAP=%d", forced)) force dut.map_id = forced[1:0];
        if ($value$plusargs("CLASS1=%d", forced)) force dut.class_p1 = forced[1:0];
        if ($value$plusargs("CLASS2=%d", forced)) force dut.class_p2 = forced[1:0];

        repeat (20) @(posedge dut.pixel_clock);
        // Walk Title -> Map Vote -> Character Select -> Countdown -> Battle with the
        // real keyboard path, as the real screen_fsm needs, then let the players land.
        repeat (3) skip_frame;
        ps2_press(9'h012); ps2_release(9'h012); skip_frame;               // P1 shoot: title
        ps2_press(9'h012); ps2_press(9'h059); skip_frame;                 // both confirm map
        ps2_release(9'h012); ps2_release(9'h059); skip_frame;
        ps2_press(9'h012); ps2_press(9'h059); skip_frame;                 // both confirm class
        ps2_release(9'h012); ps2_release(9'h059); skip_frame;
        for (count = 0; count < 200 && dut.screen != 3'd4; count = count + 1) skip_frame;
        repeat (3) skip_frame;

        for (int n = 0; n < 16; n++) begin
            $sformat(pattern, "TAP%0d=%%h", n);
            if ($value$plusargs(pattern, code)) begin
                key = code[8:0];
                ps2_press(key);
                ps2_release(key);
            end
        end
        // +WAIT=n frames between taps and holds, e.g. jump first, then act in the air.
        if ($value$plusargs("WAIT=%d", count)) repeat (count) skip_frame;
        for (int n = 0; n < 16; n++) begin
            $sformat(pattern, "HOLD%0d=%%h", n);
            if ($value$plusargs(pattern, code)) ps2_press(code[8:0]);
        end

        for (count = 0; count < frames; count = count + 1) skip_frame;
        // +EVENT=n: start polar surprise n (penguin_pkg EV_*), then wait +EVWAIT frames.
        if ($value$plusargs("EVENT=%d", forced)) begin
            force dut.game.events.next_event = forced[2:0];
            force dut.game.events.event_now = 1'b1;
            skip_frame;
            force dut.game.events.event_now = 1'b0;
            release dut.game.events.next_event;
            if ($value$plusargs("EVWAIT=%d", count)) repeat (count) skip_frame;
        end
        if ($value$plusargs("SCREEN=%d", forced)) force dut.screen = forced[2:0];
        // +CURSOR=n: the shared menu cursor (title item, or the How to Play page: 0 = 1/2, 1 = 2/2).
        if ($value$plusargs("CURSOR=%d", forced)) force dut.result_cursor = forced[1:0];
        // +BANNER=n: show a battle banner (penguin_pkg BAN_*), for the gallery.
        if ($value$plusargs("BANNER=%d", forced)) force dut.banner = forced[3:0];
        // +WINNER=1 or 2: a finished match for the Result screen (winner 2 lives, loser 0).
        if ($value$plusargs("WINNER=%d", forced)) begin
            force dut.winner = forced[1:0];
            force dut.p_lives = forced == 2 ? 4'b1000 : 4'b0010;
        end

        // Draw one full frame. Pixel (x, y) reaches the pins 3 clocks later.
        @(negedge dut.pixel_clock);
        dut.timing.v = 10'd524;
        dut.timing.h = 10'd799;
        fd = $fopen(path, "wb");
        if (fd == 0) $fatal(1, "cannot open output file");
        repeat (3) @(negedge dut.pixel_clock);
        for (int y = 0; y < 480; y++) begin
            for (int x = 0; x < 800; x++) begin
                @(negedge dut.pixel_clock);
                if (x < 640)
                    $fwrite(fd, "%c%c%c", {VGA_R, VGA_R}, {VGA_G, VGA_G}, {VGA_B, VGA_B});
            end
        end
        $fclose(fd);
        $display("p1=(%0d,%0d) p2=(%0d,%0d) lives=%0d,%0d percent=%0d,%0d",
                 $signed(dut.p_x[11:0]), $signed(dut.p_y[11:0]),
                 $signed(dut.p_x[23:12]), $signed(dut.p_y[23:12]),
                 dut.p_lives[1:0], dut.p_lives[3:2],
                 dut.p_percent[7:0], dut.p_percent[15:8]);
        $finish;
    end
endmodule
