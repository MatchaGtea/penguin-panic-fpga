// Controls the menu sequence and emits one-cycle events for the game logic.
module screen_fsm (
    input  wire        clk,
    input  wire        reset,
    input  wire        tick,
    input  wire        clear_match,
    input  wire [11:0] keys_held,
    input  wire [11:0] keys_pressed,
    input  wire        pause_pressed,
    input  wire        match_over,
    input  wire [1:0]  winner,
    output logic [2:0] screen,
    output wire        play_enable,
    output logic       new_match,
    output wire [1:0]  countdown,
    output wire [1:0]  cursor_p1, cursor_p2,
    output wire [1:0]  ready,
    output wire [1:0]  result_cursor,   // result choice; PAUSE_* on pause; 0 PLAY / 1 HOW TO PLAY on
                                        // the title; bit 0 = page (0 = 1/2, 1 = 2/2) on How to Play
    output logic       resolve_map,
    output logic       resolve_class
);
    import penguin_pkg::*;

    logic [1:0] map_cursor1, map_cursor2, class_cursor1, class_cursor2;
    logic [1:0] ready_bits, result_choice, count_value;
    logic [5:0] frame_count;
    logic [4:0] result_guard;

    // Title menu items, kept in result_choice while the title is on screen.
    localparam logic [1:0] TITLE_PLAY = 2'd0, TITLE_HOW_TO = 2'd1;

    assign play_enable = (screen == SCR_BATTLE);
    assign countdown = count_value;
    // Keep the just-confirmed cursor visible for the cycle in which config
    // consumes its registered resolve pulse.
    assign cursor_p1 = (((screen == SCR_CHAR_SELECT) && !resolve_map) || resolve_class)
                       ? class_cursor1 : map_cursor1;
    assign cursor_p2 = (((screen == SCR_CHAR_SELECT) && !resolve_map) || resolve_class)
                       ? class_cursor2 : map_cursor2;
    assign ready = ready_bits;
    assign result_cursor = result_choice;

    // Cycle a three-choice cursor without allowing the unused value 3.
    function automatic [1:0] step_choice(input [1:0] value, input logic backwards);
        begin
            if (backwards)
                step_choice = (value == 0) ? 2 : value - 1'b1;
            else
                step_choice = (value == 2) ? 0 : value + 1'b1;
        end
    endfunction

    always_ff @(posedge clk) begin
        new_match <= 1'b0;
        resolve_map <= 1'b0;
        resolve_class <= 1'b0;
        if (reset) begin
            screen <= SCR_TITLE;
            map_cursor1 <= 0; map_cursor2 <= 0;
            class_cursor1 <= 0; class_cursor2 <= 0;
            ready_bits <= 0; result_choice <= RES_REMATCH;
            count_value <= 3; frame_count <= 0; result_guard <= 0;
        end else if (clear_match) begin
            // SW0 is an explicit escape hatch back to match setup.
            screen <= SCR_MAP_VOTE;
            ready_bits <= 0;
            result_guard <= 0;
        end else if (tick) begin
            case (screen)
                SCR_TITLE: begin
                    // PLAY / HOW TO PLAY: W/S or Up/Down move, Shift confirms.
                    if (keys_pressed[K_UP] || keys_pressed[K_DOWN] ||
                        keys_pressed[6+K_UP] || keys_pressed[6+K_DOWN])
                        result_choice <= (result_choice == TITLE_PLAY) ? TITLE_HOW_TO : TITLE_PLAY;
                    if (keys_pressed[K_SHOOT] || keys_pressed[6+K_SHOOT]) begin
                        if (result_choice == TITLE_HOW_TO) begin
                            screen <= SCR_HOW_TO;
                            result_choice <= 2'd0;      // start on page 1
                        end else begin
                            screen <= SCR_MAP_VOTE;
                            ready_bits <= 0;
                        end
                    end
                end
                SCR_HOW_TO: begin
                    // A/D or Left/Right flip the page; Shift or Esc/P go back to the title.
                    if (keys_pressed[K_SHOOT] || keys_pressed[6+K_SHOOT] || pause_pressed) begin
                        screen <= SCR_TITLE;
                        result_choice <= TITLE_PLAY;
                    end else if (keys_pressed[K_LEFT] || keys_pressed[K_RIGHT] ||
                                 keys_pressed[6+K_LEFT] || keys_pressed[6+K_RIGHT])
                        result_choice <= {1'b0, ~result_choice[0]};
                end
                SCR_MAP_VOTE, SCR_CHAR_SELECT: begin
                    if (screen == SCR_MAP_VOTE) begin
                        if (!ready_bits[0]) begin
                            if (keys_pressed[K_LEFT]) map_cursor1 <= step_choice(map_cursor1, 1'b1);
                            else if (keys_pressed[K_RIGHT]) map_cursor1 <= step_choice(map_cursor1, 1'b0);
                        end
                        if (!ready_bits[1]) begin
                            if (keys_pressed[6+K_LEFT]) map_cursor2 <= step_choice(map_cursor2, 1'b1);
                            else if (keys_pressed[6+K_RIGHT]) map_cursor2 <= step_choice(map_cursor2, 1'b0);
                        end
                    end else begin
                        if (!ready_bits[0]) begin
                            if (keys_pressed[K_LEFT]) class_cursor1 <= step_choice(class_cursor1, 1'b1);
                            else if (keys_pressed[K_RIGHT]) class_cursor1 <= step_choice(class_cursor1, 1'b0);
                        end
                        if (!ready_bits[1]) begin
                            if (keys_pressed[6+K_LEFT]) class_cursor2 <= step_choice(class_cursor2, 1'b1);
                            else if (keys_pressed[6+K_RIGHT]) class_cursor2 <= step_choice(class_cursor2, 1'b0);
                        end
                    end
                    if (keys_pressed[K_DASH]) ready_bits[0] <= 1'b0;
                    if (keys_pressed[6+K_DASH]) ready_bits[1] <= 1'b0;
                    if (keys_pressed[K_SHOOT]) ready_bits[0] <= 1'b1;
                    if (keys_pressed[6+K_SHOOT]) ready_bits[1] <= 1'b1;
                    if ((keys_pressed[K_SHOOT] || (ready_bits[0] && !keys_pressed[K_DASH])) &&
                        (keys_pressed[6+K_SHOOT] || (ready_bits[1] && !keys_pressed[6+K_DASH]))) begin
                        ready_bits <= 0;
                        if (screen == SCR_MAP_VOTE) begin
                            resolve_map <= 1'b1;
                            screen <= SCR_CHAR_SELECT;
                        end else begin
                            resolve_class <= 1'b1;
                            screen <= SCR_COUNTDOWN;
                            count_value <= 3;
                            frame_count <= 0;
                            new_match <= 1'b1;
                        end
                    end
                end
                SCR_COUNTDOWN: begin
                    if (frame_count == 35) begin
                        frame_count <= 0;
                        if (count_value == 0) screen <= SCR_BATTLE;
                        else count_value <= count_value - 1'b1;
                    end else frame_count <= frame_count + 1'b1;
                end
                SCR_BATTLE: begin
                    if (pause_pressed) begin
                        screen <= SCR_PAUSE;
                        result_choice <= PAUSE_RESUME;
                    end
                    else if (match_over) begin
                        screen <= SCR_RESULT;
                        result_choice <= RES_REMATCH;
                        result_guard <= 0;
                    end
                end
                SCR_PAUSE: begin
                    // Esc/P resumes; W/S or Up/Down pick, Shift confirms.
                    if (pause_pressed) screen <= SCR_BATTLE;
                    else begin
                        if (keys_pressed[K_UP] || keys_pressed[6+K_UP])
                            result_choice <= result_choice - 2'd1;
                        else if (keys_pressed[K_DOWN] || keys_pressed[6+K_DOWN])
                            result_choice <= result_choice + 2'd1;
                        if (keys_pressed[K_SHOOT] || keys_pressed[6+K_SHOOT]) begin
                            case (result_choice)
                                PAUSE_RESUME: screen <= SCR_BATTLE;
                                PAUSE_RESTART: begin
                                    screen <= SCR_COUNTDOWN;
                                    count_value <= 3;
                                    frame_count <= 0;
                                    new_match <= 1'b1;
                                end
                                PAUSE_MAP: begin
                                    screen <= SCR_MAP_VOTE;
                                    ready_bits <= 0;
                                end
                                default: begin
                                    screen <= SCR_TITLE;
                                    result_choice <= TITLE_PLAY;
                                end
                            endcase
                        end
                    end
                end
                SCR_RESULT: begin
                    if (result_guard < 30) result_guard <= result_guard + 1'b1;
                    else begin
                        if (keys_pressed[K_LEFT] || keys_pressed[6+K_LEFT])
                            result_choice <= step_choice(result_choice, 1'b1);
                        else if (keys_pressed[K_RIGHT] || keys_pressed[6+K_RIGHT])
                            result_choice <= step_choice(result_choice, 1'b0);
                        if (keys_pressed[K_SHOOT] || keys_pressed[6+K_SHOOT]) begin
                            case (result_choice)
                                RES_REMATCH: begin
                                    screen <= SCR_COUNTDOWN;
                                    count_value <= 3;
                                    frame_count <= 0;
                                    new_match <= 1'b1;
                                end
                                RES_CHOOSE_AGAIN: begin
                                    screen <= SCR_MAP_VOTE;
                                    ready_bits <= 0;
                                end
                                default: begin
                                    screen <= SCR_TITLE;
                                    result_choice <= TITLE_PLAY;
                                end
                            endcase
                        end
                    end
                end
                default: begin
                    screen <= SCR_TITLE;
                    result_choice <= TITLE_PLAY;
                end
            endcase
        end
    end
endmodule
