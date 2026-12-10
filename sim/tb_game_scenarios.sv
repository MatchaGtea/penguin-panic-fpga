// Scenarios through arena_top: menu flow to battle, simultaneous keys, pause. Owner: Korn.
`timescale 1ns / 1ps
module tb_game_scenarios;
    import penguin_pkg::*;
    reg CLK100MHZ = 0;
    reg ps2_clk = 1, ps2_data = 1;
    wire [3:0] VGA_R, VGA_G, VGA_B;
    wire VGA_HS, VGA_VS;
    wire [15:0] LED;
    integer frames = 0;

    arena_top dut (.CLK100MHZ(CLK100MHZ), .SW(2'b00), .PS2_CLK(ps2_clk), .PS2_DATA(ps2_data),
                   .VGA_R(VGA_R), .VGA_G(VGA_G), .VGA_B(VGA_B), .VGA_HS(VGA_HS), .VGA_VS(VGA_VS),
                   .LED(LED));
    always #5 CLK100MHZ = !CLK100MHZ;
    `include "../sim/ps2_keyboard.svh"

    task automatic skip_frame;
        begin
            @(negedge dut.pixel_clock);
            // Fast-forward through vertical blank for simulation speed. This deliberately
            // writes the timing counters hierarchically; update this helper if VGA timing changes.
            dut.timing.v = 10'd479;
            dut.timing.h = 10'd797;
            repeat (8) @(negedge dut.pixel_clock);
            frames = frames + 1;
        end
    endtask

    task automatic require(input condition, input [255:0] label);
        if (!condition) $fatal(1, "%0s at frame %0d screen=%0d", label, frames, dut.screen);
    endtask

    integer fd;
    initial begin
        $dumpfile("../build/tb_game_scenarios.vcd");
        $dumpvars(0, tb_game_scenarios);
        repeat (20) @(posedge dut.pixel_clock);
        skip_frame(); skip_frame(); skip_frame();
        // Walk the real menu flow through the keyboard path: Title -> Map Vote ->
        // Character Select -> Countdown -> Battle.
        require(dut.screen == SCR_TITLE, "power-up starts on the title screen");
        // The title's second item, HOW TO PLAY: S moves down, Shift opens it, Esc goes back.
        ps2_press(9'h01B); skip_frame(); ps2_release(9'h01B); skip_frame(); // P1 S
        ps2_press(9'h012); skip_frame(); ps2_release(9'h012); skip_frame(); // P1 shoot
        require(dut.screen == SCR_HOW_TO, "title HOW TO PLAY opens the How to Play screen");
        ps2_press(9'h023); skip_frame(); ps2_release(9'h023); skip_frame(); // P1 D
        require(dut.result_cursor == 2'd1, "D flips How to Play to page 2");
        ps2_press(9'h076); skip_frame(); ps2_release(9'h076); skip_frame(); // Esc
        require(dut.screen == SCR_TITLE, "Esc returns from How to Play to the title");
        ps2_press(9'h012); skip_frame(); ps2_release(9'h012); skip_frame(); // P1 shoot
        require(dut.screen == SCR_MAP_VOTE, "title confirm opens the map vote");
        // Both players confirm in the same frame, then the class screen needs the same.
        ps2_press(9'h012); ps2_press(9'h059); skip_frame();
        ps2_release(9'h012); ps2_release(9'h059); skip_frame();
        require(dut.screen == SCR_CHAR_SELECT, "both map votes open class select");
        ps2_press(9'h012); ps2_press(9'h059); skip_frame();
        ps2_release(9'h012); ps2_release(9'h059); skip_frame();
        require(dut.screen == SCR_COUNTDOWN, "both class picks start the countdown");
        // 4 values x 36 frames; guard so a stuck countdown fails instead of hanging.
        while (dut.screen == SCR_COUNTDOWN && frames < 400) skip_frame();
        require(dut.screen == SCR_BATTLE, "countdown ends in battle");
        require(LED[15:13] == SCR_BATTLE && LED[12], "LEDs show the battle screen and running clock");

        // Confirm two-controller simultaneous key decoding through the actual top.
        ps2_press(9'h023); // P1 right
        ps2_press(9'h174); // P2 right arrow
        ps2_press(9'h01D); // P1 jump
        ps2_press(9'h175); // P2 jump
        ps2_press(9'h012); // P1 shoot/confirm
        ps2_press(9'h059); // P2 shoot/confirm
        require(dut.keys_held[1] && dut.keys_held[7] && dut.keys_held[2] && dut.keys_held[8],
                "simultaneous P1/P2 movement and jump held");
        require(dut.keys_held[4] && dut.keys_held[10], "simultaneous shoot keys held");
        ps2_release(9'h023); ps2_release(9'h174); ps2_release(9'h01D);
        ps2_release(9'h175); ps2_release(9'h012); ps2_release(9'h059);
        require(dut.keys_held == 0, "all keys release cleanly");

        // Exercise pause toggle and ensure it returns from Pause to Battle.
        ps2_press(9'h076); skip_frame(); ps2_release(9'h076); skip_frame();
        require(dut.screen == SCR_PAUSE, "Esc pauses the battle");
        ps2_press(9'h04D); skip_frame(); ps2_release(9'h04D); skip_frame();
        require(dut.screen == SCR_BATTLE, "P resumes the battle");

        fd = $fopen("../build/tb_game_scenarios.txt", "w");
        if (!fd) $fatal(1, "cannot create scenario evidence file");
        $fwrite(fd, "PASS top-level input smoke test; frames=%0d screen=%0d held=%h\n", frames, dut.screen, dut.keys_held);
        $fclose(fd);
        $display("PASS: arena_top keyboard smoke scenarios; menu flow Title to Battle");
        $finish;
    end
endmodule
