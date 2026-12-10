module tb_weapon_system;
    logic clk=0, reset=1, tick=0, running=1, crate_rush=0, golden_crate=0;
    logic [23:0] p_x=0, p_y=0;
    logic [1:0] can_pickup=0, respawn=0, want_fire=0;
    logic [5:0] free_slots=0;
    logic [9:0] crate_spawn_x=10'd120, crate_floor_y=10'd50;
    wire [2:0] crate_slot, crate_type;
    wire [1:0] fire;
    wire [5:0] weapon_id;
    wire [11:0] ammo;
    wire crate_visible, crate_falling;
    wire [9:0] crate_x, crate_y;
    wire crate_golden;
    wire [1:0] overcharge;
    weapon_system dut (.*);
    always #5 clk=~clk;

    task automatic frame;
        begin @(negedge clk); tick=1; @(posedge clk); #1; tick=0; @(negedge clk); end
    endtask
    integer i, guard, shots;
    reg [2:0] expected_weapon;
    reg [5:0] starting_ammo;
    reg [5:0] slot_seen, type_seen;
    reg paused_visible, paused_falling;
    reg [9:0] paused_y;
    integer crates;
    initial begin
        repeat(2) @(negedge clk); reset=0;
        free_slots=6'b001001; want_fire=2'b01;
        #1; if (fire!==2'b01) $fatal(1,"Pulse fire/slot gating incorrect: %b",fire);
        frame(); if (ammo!==0 || weapon_id!==0) $fatal(1,"Pulse should have unlimited ammo");
        if (fire[0]) $fatal(1,"cooldown did not block immediate refire");
        want_fire=0; repeat(12) frame();
        want_fire=1; #1; if (!fire[0]) $fatal(1,"Pulse cooldown did not expire");
        want_fire=0;

        // Paused frames do not advance the initial crate timer.
        running=0; tick=1; repeat(240) @(posedge clk); tick=0;
        if (crate_visible) $fatal(1,"crate timer advanced while paused");
        running=1;
        guard=13; // 13 running frames were used by the Pulse cooldown checks above.
        while (!crate_visible && guard<235) begin frame(); guard=guard+1; end
        if (!crate_visible) $fatal(1,"first crate did not spawn after its delay");
        if (guard!=228) $fatal(1,"first crate timing was %0d frames, expected 228",guard);
        if (!crate_falling || crate_y!=20 || crate_x!=crate_spawn_x)
            $fatal(1,"crate initial state/coordinates incorrect");
        expected_weapon=crate_type;
        can_pickup=2'b11;
        p_x={2{ {2'b00,crate_x} }};
        p_y={2{ {2'b00,crate_y} }};
        frame();
        if (crate_visible) $fatal(1,"crate did not disappear after pickup");
        if (weapon_id[2:0]!==expected_weapon || weapon_id[5:3]!==0)
            $fatal(1,"simultaneous pickup should award P1 only");
        starting_ammo=ammo[5:0];
        if (starting_ammo==0) $fatal(1,"crate weapon did not receive finite ammo");

        // Fire every round in the picked-up weapon; the last round returns to Pulse.
        can_pickup=0; want_fire=1; free_slots=6'b001111;
        shots=0; guard=0;
        while (weapon_id[2:0]!=0 && guard<2000) begin
            if (fire[0]) begin frame(); shots=shots+1; end
            else frame();
            guard=guard+1;
        end
        if (weapon_id[2:0]!=0 || ammo[5:0]!=0 || shots==0 || shots>starting_ammo)
            $fatal(1,"empty ammo did not return to Pulse (weapon=%0d shots=%0d start=%0d ammo=%0d guard=%0d)",weapon_id[2:0],shots,starting_ammo,ammo[5:0],guard);
        want_fire=0;
        respawn=2'b01; frame(); respawn=0;
        if (weapon_id[2:0]!=0 || ammo[5:0]!=0) $fatal(1,"respawn did not reset P1 weapon");

        // Unclaimed crates expire; collect 24 of them and check the random choices vary:
        // slots 0..5 must all be reachable, weapons must come from RAPID..SHOTGUN only.
        running=1; can_pickup=0; want_fire=0; slot_seen=0; type_seen=0; crates=0; guard=0;
        while (crates<24 && guard<60000) begin
            frame(); guard=guard+1;
            if (crate_visible && crate_falling && crate_y==20) begin
                if (crate_slot>5 || crate_type==0 || crate_type>6)
                    $fatal(1,"crate picked an invalid slot %0d or weapon %0d",crate_slot,crate_type);
                slot_seen[crate_slot]=1'b1; type_seen[crate_type-1]=1'b1;
                crates=crates+1;
            end
        end
        if (crates<24) $fatal(1,"only %0d crates spawned in %0d frames",crates,guard);
        if (slot_seen==0 || (slot_seen & (slot_seen-1))==0 || $countones(slot_seen)<4)
            $fatal(1,"crate slots not varied enough: %b",slot_seen);
        if ($countones(type_seen)<4) $fatal(1,"crate weapons not varied enough: %b",type_seen);

        // No clocked state changes while paused, and fire is disabled.
        // A crate may still be on screen here, so compare its state before and after.
        running=0; want_fire=2'b11; free_slots=6'b001001; #1;
        if (fire!=0) $fatal(1,"fire asserted while match paused");
        paused_visible=crate_visible; paused_falling=crate_falling; paused_y=crate_y;
        tick=1; repeat(20) @(posedge clk); tick=0;
        if (crate_visible!==paused_visible || crate_falling!==paused_falling || crate_y!==paused_y)
            $fatal(1,"paused crate state changed unexpectedly");
        // Golden Fish: a gold crate comes at once; the player who takes it is
        // overcharged for 480 frames (Pulse gap 13 -> 6 frames).
        running=1; want_fire=0; can_pickup=0; p_x=0; p_y=0;
        while (crate_visible) frame();
        golden_crate=1; frame(); golden_crate=0;
        frame();
        if (!crate_visible || !crate_golden) $fatal(1,"Golden Fish did not drop a gold crate at once");
        can_pickup=2'b10;
        p_x={ {2'b00,crate_x}, 12'd0 }; p_y={ {2'b00,crate_y}, 12'd0 };
        frame();
        if (crate_visible || crate_golden || overcharge!=2'b10) $fatal(1,"gold crate did not overcharge P2");
        can_pickup=0;
        while (weapon_id[5:3]!=0) begin want_fire=2'b10; free_slots=6'b111000; frame(); end
        want_fire=0; repeat(20) frame();
        want_fire=2'b10; #1; if (!fire[1]) $fatal(1,"overcharged P2 cannot fire");
        frame(); want_fire=0; repeat(5) frame();
        want_fire=2'b10; #1; if (!fire[1]) $fatal(1,"overcharge did not shorten the Pulse gap");
        want_fire=0;
        repeat(480) frame();
        if (overcharge!=0) $fatal(1,"overcharge did not end after 8 s");
        $display("PASS tb_weapon_system"); $finish;
    end
endmodule
