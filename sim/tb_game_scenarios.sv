// Smoke scenarios through arena_top; merged menu and crate flows are noted below. Owner: Korn.
`timescale 1ns / 1ps
module tb_game_scenarios;
    import penguin_pkg::*;
    reg CLK100MHZ = 0;
    reg ps2_clk = 1, ps2_data = 1;
    wire [3:0] VGA_R, VGA_G, VGA_B;
    wire VGA_HS, VGA_VS;
    integer frames = 0;

    arena_top dut (.CLK100MHZ(CLK100MHZ), .SW(1'b0), .PS2_CLK(ps2_clk), .PS2_DATA(ps2_data),
                   .VGA_R(VGA_R), .VGA_G(VGA_G), .VGA_B(VGA_B), .VGA_HS(VGA_HS), .VGA_VS(VGA_VS));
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
        // Current integration uses the screen_fsm stub: it starts directly in Battle,
        // but the following injected pause edge is an explicit issue check below.

        // Confirm two-controller simultaneous key decoding through the actual top.
        ps2_press(9'h023); // P1 right
        ps2_press(9'h174); // P2 right arrow
        ps2_press(9'h01D); // P1 jump
        ps2_press(9'h175); // P2 jump
        ps2_press(9'h021); // P1 shoot/confirm
        ps2_press(9'h054); // P2 shoot/confirm
        require(dut.keys_held[1] && dut.keys_held[7] && dut.keys_held[2] && dut.keys_held[8],
                "simultaneous P1/P2 movement and jump held");
        require(dut.keys_held[4] && dut.keys_held[10], "simultaneous shoot keys held");
        ps2_release(9'h023); ps2_release(9'h174); ps2_release(9'h01D);
        ps2_release(9'h175); ps2_release(9'h021); ps2_release(9'h054);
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
        $display("PASS: arena_top keyboard smoke scenarios; menu flow pending screen_fsm merge");
        $finish;
    end
endmodule
