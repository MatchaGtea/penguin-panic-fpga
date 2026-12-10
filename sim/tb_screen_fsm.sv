module tb_screen_fsm;
    import penguin_pkg::*;
    logic clk=0, reset=1, tick=0, clear_match=0;
    logic [11:0] keys_held=0, keys_pressed=0;
    logic pause_pressed=0, match_over=0;
    logic [1:0] winner=0;
    wire [2:0] screen;
    wire play_enable;
    wire new_match;
    wire [1:0] countdown, cursor_p1, cursor_p2, ready, result_cursor;
    wire resolve_map, resolve_class;
    wire [1:0] map_id, class_p1, class_p2;
    screen_fsm dut (.*);
    arena_config config_dut (.clk(clk), .reset(reset), .resolve_map(resolve_map),
        .resolve_class(resolve_class), .cursor_p1(cursor_p1), .cursor_p2(cursor_p2),
        .map_id(map_id), .class_p1(class_p1), .class_p2(class_p2));
    always #5 clk=~clk;

    task automatic step_tick;
        begin
            @(negedge clk); tick=1;
            @(posedge clk); #1; tick=0; keys_pressed=0;
            @(negedge clk);
        end
    endtask
    task automatic press(input integer key);
        begin keys_pressed=12'b1 << key; step_tick(); end
    endtask
    task automatic expect_screen(input [2:0] expected, input [255:0] label_text);
        begin if (screen !== expected) $fatal(1,"%0s: screen=%0d expected=%0d",label_text,screen,expected); end
    endtask
    integer i;
    initial begin
        repeat (2) @(negedge clk); reset=0; step_tick();
        expect_screen(SCR_TITLE,"reset enters title");
        // Title menu: PLAY / HOW TO PLAY (cursor 0 / 1 on result_cursor).
        if (result_cursor!=0) $fatal(1,"title does not start on PLAY");
        press(K_DOWN); if (result_cursor!=1) $fatal(1,"title cursor did not move down to HOW TO PLAY");
        press(6+K_UP); if (result_cursor!=0) $fatal(1,"title cursor did not move back up to PLAY");
        press(6+K_DOWN); if (result_cursor!=1) $fatal(1,"P2 down did not move the title cursor");
        keys_held[K_DOWN]=1; repeat(3) step_tick(); keys_held=0;
        if (result_cursor!=1) $fatal(1,"held title direction repeated without a new press");
        press(K_SHOOT); expect_screen(SCR_HOW_TO,"Shift on HOW TO PLAY opens How to Play");
        if (result_cursor!=0) $fatal(1,"How to Play does not start on page 1");
        press(K_RIGHT); if (result_cursor!=1) $fatal(1,"D did not flip to page 2");
        press(6+K_LEFT); if (result_cursor!=0) $fatal(1,"P2 Left did not flip back to page 1");
        press(K_LEFT); if (result_cursor!=1) $fatal(1,"A did not flip the page");
        press(K_UP); press(K_DASH); expect_screen(SCR_HOW_TO,"other keys do nothing on How to Play");
        press(K_SHOOT); expect_screen(SCR_TITLE,"Shift on How to Play returns to the title");
        if (result_cursor!=0) $fatal(1,"title cursor did not reset to PLAY");
        press(K_DOWN); press(6+K_SHOOT); expect_screen(SCR_HOW_TO,"P2 Shift also opens How to Play");
        pause_pressed=1; step_tick(); pause_pressed=0;
        expect_screen(SCR_TITLE,"Esc/P on How to Play returns to the title");
        if (result_cursor!=0) $fatal(1,"title cursor did not reset to PLAY after Esc");
        press(K_DOWN); press(K_SHOOT); expect_screen(SCR_HOW_TO,"How to Play opens again");
        clear_match=1; step_tick(); clear_match=0;
        expect_screen(SCR_MAP_VOTE,"SW0 leaves How to Play for the map vote");
        reset=1; step_tick(); reset=0;
        expect_screen(SCR_TITLE,"reset returns to title from the map vote");
        // Shift on PLAY (the default item) still starts the match setup.
        press(K_SHOOT); expect_screen(SCR_MAP_VOTE,"title confirm enters map vote");
        press(K_RIGHT); if (cursor_p1!=1) $fatal(1,"P1 map cursor did not move");
        keys_held[K_RIGHT]=1; repeat(3) step_tick(); keys_held=0;
        if (cursor_p1!=1) $fatal(1,"held direction repeated without a new press");
        press(K_SHOOT); if (!ready[0]) $fatal(1,"P1 confirmation not held");
        press(K_DASH); if (ready[0]) $fatal(1,"dash did not cancel P1 confirmation");
        press(K_SHOOT);
        // Holding the same decoded press over clocks without a tick cannot advance menus.
        keys_pressed=12'b1 << (6+K_SHOOT); repeat (8) @(negedge clk);
        expect_screen(SCR_MAP_VOTE,"no transition without tick");
        step_tick();
        expect_screen(SCR_CHAR_SELECT,"both map votes resolve");
        if (!resolve_map) $fatal(1,"map resolve pulse missing");
        if (cursor_p1!=1) $fatal(1,"map cursor was not held through resolve pulse");
        step_tick(); if (resolve_map) $fatal(1,"map resolve pulse repeated");
        if (!((map_id==0) || (map_id==1))) $fatal(1,"map vote was not captured");
        press(K_RIGHT); if (cursor_p1!=1) $fatal(1,"class cursor did not move");
        press(K_SHOOT); press(6+K_SHOOT);
        expect_screen(SCR_COUNTDOWN,"class confirmation enters countdown");
        if (!new_match || !resolve_class) $fatal(1,"class resolve/new-match event missing");
        if (cursor_p1!=1) $fatal(1,"class cursor was not held through resolve pulse");
        if (countdown!=3) $fatal(1,"countdown did not start at 3");
        step_tick();
        if (new_match || resolve_class) $fatal(1,"new-match/resolve pulse lasted more than one clock");
        for (i=1;i<36;i=i+1) step_tick();
        if (countdown!=2) $fatal(1,"countdown 3 did not last 36 frames");
        for (i=0;i<36;i=i+1) step_tick();
        if (countdown!=1) $fatal(1,"countdown 2 did not last 36 frames");
        for (i=0;i<36;i=i+1) step_tick();
        if (countdown!=0) $fatal(1,"countdown 1 did not last 36 frames");
        for (i=0;i<36;i=i+1) step_tick();
        expect_screen(SCR_BATTLE,"countdown completes after four 36-frame values");
        if (class_p1!=1 || class_p2!=0) $fatal(1,"class votes were not captured");
        if (!play_enable) $fatal(1,"battle does not enable play");
        pause_pressed=1; step_tick(); pause_pressed=0;
        expect_screen(SCR_PAUSE,"pause enters paused screen");
        pause_pressed=1; step_tick(); pause_pressed=0;
        expect_screen(SCR_BATTLE,"pause resumes battle");
        // Pause menu: Resume / Restart / Map select / Title.
        pause_pressed=1; step_tick(); pause_pressed=0;
        if (result_cursor!=PAUSE_RESUME) $fatal(1,"pause menu does not start on Resume");
        press(6+K_UP); if (result_cursor!=PAUSE_TITLE) $fatal(1,"pause cursor does not wrap up to Title");
        press(K_DOWN); press(K_DOWN); if (result_cursor!=PAUSE_RESTART) $fatal(1,"pause cursor does not move down");
        press(K_SHOOT); expect_screen(SCR_COUNTDOWN,"pause Restart starts a new countdown");
        if (!new_match) $fatal(1,"pause Restart did not pulse new_match");
        for (i=0;i<4*36;i=i+1) step_tick();
        expect_screen(SCR_BATTLE,"countdown after Restart reaches battle");
        pause_pressed=1; step_tick(); pause_pressed=0;
        press(K_SHOOT); expect_screen(SCR_BATTLE,"pause Resume with Shift returns to battle");
        match_over=1; step_tick(); match_over=0;
        expect_screen(SCR_RESULT,"match over enters result");
        press(K_SHOOT); expect_screen(SCR_RESULT,"result ignores input during guard");
        for(i=0;i<30;i=i+1) step_tick();
        press(K_SHOOT); expect_screen(SCR_COUNTDOWN,"rematch returns to countdown");
        if (!new_match) $fatal(1,"rematch did not pulse new_match");
        step_tick(); if(new_match) $fatal(1,"rematch pulse repeated");
        for(i=0;i<143;i=i+1) step_tick();
        expect_screen(SCR_BATTLE,"rematch countdown completes");
        match_over=1; step_tick(); match_over=0;
        expect_screen(SCR_RESULT,"second match reaches result");
        for(i=0;i<30;i=i+1) step_tick();
        press(K_RIGHT); if(result_cursor!=RES_CHOOSE_AGAIN) $fatal(1,"result cursor did not move");
        press(K_SHOOT); expect_screen(SCR_MAP_VOTE,"choose again returns to map vote");
        clear_match=1; step_tick(); clear_match=0;
        expect_screen(SCR_MAP_VOTE,"SW0 returns to map vote");
        reset=1; step_tick(); reset=0;
        expect_screen(SCR_TITLE,"reset returns to title");
        press(K_SHOOT); press(K_SHOOT); press(6+K_SHOOT);
        expect_screen(SCR_CHAR_SELECT,"map vote can be started after returning to title");
        step_tick();
        press(K_SHOOT); press(6+K_SHOOT);
        expect_screen(SCR_COUNTDOWN,"class vote can be restarted");
        step_tick(); for(i=0;i<143;i=i+1) step_tick();
        expect_screen(SCR_BATTLE,"third test match starts");
        match_over=1; step_tick(); match_over=0;
        for(i=0;i<30;i=i+1) step_tick();
        press(K_RIGHT); press(K_RIGHT);
        if(result_cursor!=RES_TITLE) $fatal(1,"result title option unreachable");
        press(K_SHOOT); expect_screen(SCR_TITLE,"result title option returns to title");
        if (result_cursor!=0) $fatal(1,"result title option did not reset the title cursor to PLAY");
        $display("PASS tb_screen_fsm"); $finish;
    end
endmodule
