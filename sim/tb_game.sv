// Game rules, checked directly on arena_game with its own test arena, so that
// changing the real maps does not break these tests. Owner: lead.
`timescale 1ns / 1ps
module tb_game;
    import penguin_pkg::*;

    reg clk = 0, reset = 1, tick = 0, play_enable = 1, new_match = 0;
    reg [11:0] keys_held = 0, keys_pressed = 0;
    reg [1:0] class_p1 = 0, class_p2 = 0;

    reg [11:0] plat_valid = 0, plat_drop = 0;
    reg [143:0] plat_x0 = 0, plat_x1 = 0, plat_y = 0;
    reg has_floe = 0, has_wind = 0;
    reg signed [11:0] floe_start_x = 294, floe_min_x = 260, floe_max_x = 328;
    reg signed [11:0] floe_y = 300, floe_w = 52;

    wire [1:0] fire, want_fire, respawn, can_pickup;
    wire [5:0] free_slots;
    wire running, match_over;
    wire [23:0] p_x, p_y, shot_kind;
    wire [1:0] p_face, p_visible, p_hurt, p_chilled, p_shockwave, p_flap;
    wire [1:0] p_dash_ready, p_skill_ready, winner;
    wire [5:0] p_anim;
    wire [3:0] p_lives;
    wire [15:0] p_percent;
    wire [95:0] shot_x, shot_y;
    wire [7:0] shot_visible, shot_flash, shot_right;
    wire signed [11:0] floe_x;

    arena_game dut (
        .clk(clk), .reset(reset), .tick(tick), .play_enable(play_enable),
        .new_match(new_match), .keys_held(keys_held), .keys_pressed(keys_pressed),
        .class_p1(class_p1), .class_p2(class_p2),
        .plat_valid(plat_valid), .plat_drop(plat_drop), .plat_x0(plat_x0),
        .plat_x1(plat_x1), .plat_y(plat_y),
        .spawn_x({12'd400, 12'd100}), .spawn_y({12'd260, 12'd260}),
        .kill_left(-12'sd96), .kill_right(12'sd704), .kill_bottom(12'sd512),
        .has_floe(has_floe), .floe_start_x(floe_start_x), .floe_min_x(floe_min_x),
        .floe_max_x(floe_max_x), .floe_y(floe_y), .floe_w(floe_w),
        .has_wind(has_wind), .wind_x0(12'sd0), .wind_x1(12'sd640),
        .wind_top(12'sd0), .wind_bottom(12'sd280),
        .fire(fire), .weapon_id(6'd0), .overcharge(2'b00),
        .want_fire(want_fire), .free_slots(free_slots),
        .respawn(respawn), .can_pickup(can_pickup), .running(running),
        .p_x(p_x), .p_y(p_y), .p_face(p_face), .p_visible(p_visible), .p_hurt(p_hurt),
        .p_chilled(p_chilled), .p_shockwave(p_shockwave), .p_flap(p_flap),
        .p_dash_ready(p_dash_ready), .p_skill_ready(p_skill_ready), .p_anim(p_anim),
        .p_lives(p_lives), .p_percent(p_percent), .shot_x(shot_x), .shot_y(shot_y),
        .shot_visible(shot_visible), .shot_flash(shot_flash), .shot_right(shot_right),
        .shot_kind(shot_kind), .floe_x(floe_x), .match_over(match_over), .winner(winner)
    );
    always #20 clk = !clk;

    // A minimal gun: fires whenever asked, 13 frames apart.
    integer cooldown [0:1];
    for (genvar i = 0; i < 2; i++) begin : gun
        assign fire[i] = want_fire[i] && cooldown[i] == 0 && free_slots[i*3 +: 3] != 0;
        always @(posedge clk)
            if (reset || new_match) cooldown[i] <= 0;
            else if (tick && running)
                cooldown[i] <= fire[i] ? 12 : cooldown[i] > 0 ? cooldown[i] - 1 : 0;
    end

    // ---------------- helpers --------------------------------------------
    function integer X(input integer i); X = $signed(p_x[i*12 +: 12]); endfunction
    function integer Y(input integer i); Y = $signed(p_y[i*12 +: 12]); endfunction
    function integer PCT(input integer i); PCT = p_percent[i*8 +: 8]; endfunction
    function integer LIVES(input integer i); LIVES = p_lives[i*2 +: 2]; endfunction

    task frame;
        begin
            @(negedge clk) tick = 1;
            @(negedge clk) tick = 0;
            keys_pressed = 0;       // like key_decoder after a tick
            @(negedge clk);
        end
    endtask

    task frames(input integer n); repeat (n) frame; endtask

    task hold(input integer player, input integer key);
        keys_held[player * 6 + key] = 1;
    endtask
    task press(input integer player, input integer key);
        begin
            keys_held[player * 6 + key] = 1;
            keys_pressed[player * 6 + key] = 1;
        end
    endtask
    task release_all;
        begin keys_held = 0; keys_pressed = 0; end
    endtask

    task platform(input integer n, input integer x0, x1, y, input drop);
        begin
            plat_valid[n] = 1;
            plat_drop[n] = drop;
            plat_x0[n*12 +: 12] = x0;
            plat_x1[n*12 +: 12] = x1;
            plat_y[n*12 +: 12] = y;
        end
    endtask

    task flat_arena;
        begin
            plat_valid = 0;
            platform(0, 0, 640, 300, 0);
            platform(1, 200, 300, 220, 1);
            has_floe = 0;
            has_wind = 0;
        end
    endtask

    task restart(input [1:0] one, input [1:0] two);
        begin
            release_all;
            class_p1 = one;
            class_p2 = two;
            play_enable = 1;
            @(negedge clk) new_match = 1;
            @(negedge clk) new_match = 0;
            frames(5);
        end
    endtask

    // Put a penguin somewhere (top-left pixel), standing still.
    task place(input integer player, input integer x, input integer y, input face);
        begin
            if (player == 0) begin
                dut.player[0].body.x = x * 16; dut.player[0].body.y = y * 16;
                dut.player[0].body.vx = 0;     dut.player[0].body.vy = 0;
                dut.player[0].body.face = face;
                dut.player[0].body.grounded = 0; dut.player[0].body.coyote = 0;
            end else begin
                dut.player[1].body.x = x * 16; dut.player[1].body.y = y * 16;
                dut.player[1].body.vx = 0;     dut.player[1].body.vy = 0;
                dut.player[1].body.face = face;
                dut.player[1].body.grounded = 0; dut.player[1].body.coyote = 0;
            end
        end
    endtask

    task check(input condition, input [511:0] what);
        begin
            if (!condition)
                $fatal(1, "%0s  (p1=%0d,%0d %0d%%  p2=%0d,%0d %0d%%  floe=%0d)",
                       what, X(0), Y(0), PCT(0), X(1), Y(1), PCT(1), floe_x);
            $display("  ok: %0s", what);
        end
    endtask

    // Shoot P2 once from the left; return how far P2 was pushed.
    task shoot_once(input integer start_percent, output integer travelled);
        integer from;
        begin
            restart(CLS_HEAVY, CLS_HEAVY);
            place(0, 100, 260, 1);
            place(1, 300, 260, 0);
            frames(3);
            dut.player[1].body.percent = start_percent;
            from = X(1);
            press(0, K_SHOOT);
            frame;
            release_all;
            frames(90);
            travelled = X(1) - from;
        end
    endtask

    integer near_push, far_push, top, first_top, bullet_before, earlier;

    // Start one polar surprise now (EV_* from penguin_pkg).
    task surprise(input [2:0] which);
        begin
            force dut.events.next_event = which;
            force dut.events.event_now = 1'b1;
            frame;
            force dut.events.event_now = 1'b0;
            release dut.events.next_event;
        end
    endtask

    initial begin
        // Surprises only where a test asks for one.
        force dut.events.event_now = 1'b0;
        flat_arena;
        repeat (3) @(negedge clk);
        reset = 0;

        // ---- countdown: a new match is set up but not running yet ----
        play_enable = 0;
        @(negedge clk) new_match = 1;
        @(negedge clk) new_match = 0;
        frames(3);
        check(p_anim == {ANIM_IDLE, ANIM_IDLE}, "penguins stand (not fall) before the battle starts");

        // ---- movement ----
        restart(CLS_AGILE, CLS_HEAVY);
        frames(10);
        check(Y(0) == 260 && Y(1) == 260 && LIVES(0) == 3 && LIVES(1) == 3,
              "both penguins start on the ground with 3 lives");
        earlier = X(0);
        hold(0, K_RIGHT); hold(1, K_LEFT);
        frames(20);
        check(X(0) > earlier + 40 && X(1) < 400 - 40, "both players move at the same time");
        restart(CLS_AGILE, CLS_HEAVY);
        press(0, K_UP);
        top = 999;
        repeat (60) begin frame; release_all; if (Y(0) < top) top = Y(0); end
        check(top < 210 && Y(0) == 260, "jump goes up and lands again");
        first_top = top;
        press(0, K_UP); frame; release_all; frames(20);
        press(0, K_UP);
        top = 999;
        repeat (80) begin frame; release_all; if (Y(0) < top) top = Y(0); end
        check(top < first_top - 20, "second jump goes higher");

        place(0, 220, 180, 1); frames(3);
        check(Y(0) == 180, "stands on the upper platform");
        press(0, K_DOWN); frame; release_all; frames(60);
        check(Y(0) == 260, "Down drops through a one-way platform");

        // ---- shooting and knockback percentage ----
        shoot_once(0, near_push);
        check(PCT(1) > 0 && PCT(0) == 0, "a hit raises only the target percentage");
        shoot_once(120, far_push);
        check(far_push > near_push && near_push > 0, "higher percentage flies farther");

        // ---- pause ----
        restart(CLS_HEAVY, CLS_HEAVY);
        place(0, 100, 260, 1); place(1, 500, 260, 0); frames(3);
        press(0, K_SHOOT); frame; release_all; frames(3);
        check(shot_visible[0], "a bullet is flying");
        bullet_before = shot_x[11:0];
        play_enable = 0; frames(20);
        check(shot_x[11:0] == bullet_before && shot_visible[0], "pause freezes the bullet");
        play_enable = 1; frames(2);
        check($signed(shot_x[11:0]) > bullet_before, "resume continues from the same place");

        // ---- Agile snowball ----
        restart(CLS_AGILE, CLS_HEAVY);
        place(0, 100, 260, 1); place(1, 220, 260, 0); frames(3);
        hold(0, K_DOWN); press(0, K_SHOOT); frame;
        check(shot_visible[0] && shot_kind[2:0] == W_SNOWBALL, "Down+shoot throws a snowball");
        release_all;
        earlier = 0;
        repeat (30) begin frame; if (p_chilled[1]) earlier = 1; end
        check(PCT(1) > 0 && earlier == 1, "snowball adds percentage and chills");

        // ---- Heavy slam ----
        restart(CLS_HEAVY, CLS_AGILE);
        place(1, 450, 260, 0); frames(3);
        place(0, 380, 120, 1);
        hold(0, K_DOWN); press(0, K_DASH); frame; release_all;
        frame;
        check(p_anim[2:0] == ANIM_SLAM, "Down+dash in the air starts the slam");
        frames(30);
        check(PCT(1) > 0, "slam landing knocks the nearby rival");

        // ---- High Jumper deflect and glide ----
        restart(CLS_AGILE, CLS_HIGH_JUMPER);
        place(0, 100, 260, 1); place(1, 320, 260, 0); frames(3);
        press(0, K_SHOOT); frame; release_all;
        while ($signed(shot_x[11:0]) < 270) frame;
        place(1, 320, 252, 0);
        press(1, K_UP); frame; release_all; frame;
        check(shot_visible[0] && !shot_right[0], "second jump turns the shot back");
        frames(40);
        check(PCT(0) > 0 && PCT(1) == 0, "the returned shot hits the shooter");

        restart(CLS_AGILE, CLS_HIGH_JUMPER);
        place(1, 500, 0, 0);
        hold(1, K_UP);
        frames(30);
        check(Y(1) < 120 && p_anim[5:3] == ANIM_GLIDE, "holding jump glides slowly");

        // ---- belly slide and dash ----
        restart(CLS_HEAVY, CLS_HEAVY);
        place(0, 100, 260, 1); place(1, 200, 260, 0); frames(3);
        hold(0, K_DOWN); press(0, K_DASH); frame; release_all; frames(25);
        check(PCT(1) > 0, "belly slide bowls the rival over");
        restart(CLS_HEAVY, CLS_HEAVY);
        place(0, 100, 260, 1); frames(3);
        press(0, K_DASH); frame; release_all; frames(12);
        earlier = X(0);
        check(earlier > 150 && !p_dash_ready[0], "dash moves quickly and has a cooldown");

        // ---- Stone Floe ----
        plat_valid = 0;
        platform(0, 20, 260, 300, 0);
        platform(1, 380, 620, 300, 0);
        has_floe = 1;
        restart(CLS_AGILE, CLS_AGILE);
        place(0, 200, 260, 1); place(1, 304, 260, 0); frames(4);
        check(floe_x == 294 && Y(1) == 260, "a penguin can stand on the floe");
        earlier = X(1);
        hold(0, K_DOWN); press(0, K_DASH); frame; release_all;
        frames(40);
        check(floe_x == 328, "belly slide pushes the floe to the other side");
        check(X(1) > earlier + 20, "the rider travels with the floe");
        check(LIVES(0) == 3 && LIVES(1) == 3, "nobody fell while pushing");

        // ---- Ice Cavern wind ----
        flat_arena;
        restart(CLS_AGILE, CLS_AGILE);
        place(0, 100, 20, 1); place(1, 400, 20, 0);
        frames(12);
        earlier = Y(0);
        has_wind = 1;
        place(0, 100, 20, 1);
        frames(12);
        check(Y(0) < earlier, "rising wind slows the fall");

        // ---- polar surprises ----
        flat_arena;
        restart(CLS_AGILE, CLS_AGILE);
        place(0, 120, 260, 1); place(1, 500, 260, 0);
        frames(5);
        earlier = X(0);
        surprise(EV_BLIZZARD);
        frames(30);
        check(X(0) != earlier && dut.blizzard[0], "blizzard blows a standing penguin sideways");
        frames(400);
        earlier = X(0);
        frames(10);
        check(X(0) == earlier && !dut.blizzard[0], "the blizzard stops after 7 s");

        restart(CLS_AGILE, CLS_AGILE);
        place(0, 230, 160, 1);                        // on the drop-through platform (y 220)
        frames(20);
        check(Y(0) == 180, "standing on the upper platform before it cracks");
        surprise(EV_CRACK);
        frames(90);
        check(Y(0) == 180 && dut.crack_state == 1, "a cracking platform still holds for 1.6 s");
        frames(30);
        check(Y(0) > 200 && dut.crack_state == 2, "the broken platform drops the penguin");
        frames(280);
        check(dut.crack_state == 0 && dut.plat_solid[1], "the platform comes back after 4.5 s");

        restart(CLS_AGILE, CLS_AGILE);
        force dut.orca.from_right = 1'b0;            // leaps left to right from x 410
        platform(2, 500, 560, 438, 0);                // a ledge on its path
        place(0, 518, 398, 1);
        frames(10);
        earlier = PCT(0);
        surprise(EV_ORCA);
        frames(64 + 30);
        check(PCT(0) >= earlier + 25, "the orca leaping out of the sea hits the penguin (+25 %)");
        frames(80);
        check(!dut.orca_leaping && !dut.orca_warning, "the orca goes back into the sea");
        release dut.orca.from_right;
        plat_valid[2] = 0;

        // ---- falling out, winning, rematch ----
        flat_arena;
        restart(CLS_AGILE, CLS_AGILE);
        dut.player[1].body.percent = 90;
        place(1, 720, 100, 0); frame;
        check(LIVES(1) == 2 && LIVES(0) == 3 && PCT(1) == 0 && X(1) == 400,
              "falling out costs one life and resets the percentage");
        frame;
        check(!running, "a ring-out holds the match for a moment (hitstop)");
        frames(6);
        check(running, "the match goes on after the hitstop");
        dut.player[0].body.lives = 1;
        dut.player[1].body.lives = 1;
        frames(8);      // dropping lives by hand also looks like a ring-out: wait out its hitstop
        check(PCT(0) >= 100 && PCT(1) >= 100, "sudden death: both on the last life start at 100%");
        place(1, 400, 520, 0); frame;
        check(match_over && winner == WIN_P1 && !running, "last life lost: P1 wins");
        earlier = X(0);
        hold(0, K_RIGHT); frames(10);
        check(X(0) == earlier, "nothing moves after the match ends");
        restart(CLS_AGILE, CLS_AGILE);
        check(LIVES(0) == 3 && LIVES(1) == 3 && !match_over, "rematch gives 3 lives again");

        $display("PASS: all game rules");
        $finish;
    end
endmodule
