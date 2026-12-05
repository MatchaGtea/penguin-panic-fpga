// Which screen the game is on.  OWNER: Chaiwat.  >>> STUB: replace me <<<
// See docs/tasks/01-chaiwat.md.  Keep the port list unchanged.
//
// Stub behaviour: start a match at once; Esc/P pauses; after a result any
// shoot key starts again.
module screen_fsm (
    input  wire        clk,
    input  wire        reset,           // power-up: go to Title
    input  wire        tick,            // one clock per frame
    input  wire        clear_match,     // SW0: go to Map Vote
    input  wire [11:0] keys_held,
    input  wire [11:0] keys_pressed,    // new presses, valid until next tick
    input  wire        pause_pressed,
    input  wire        match_over,      // from arena_game
    input  wire [1:0]  winner,
    output logic [2:0] screen,          // penguin_pkg::SCR_*
    output wire        play_enable,     // 1 only while the battle is running
    output logic       new_match,       // one-clock pulse: reset the match
    output wire [1:0]  countdown,       // 3,2,1 then 0 = GO
    output wire [1:0]  cursor_p1, cursor_p2,   // map or class under cursor
    output wire [1:0]  ready,           // {P2, P1} has confirmed
    output wire [1:0]  result_cursor,   // penguin_pkg::RES_*
    output wire        resolve_map,     // pulse: both map votes are in
    output wire        resolve_class    // pulse: both classes are confirmed
);
    import penguin_pkg::*;

    logic started;

    assign play_enable = screen == SCR_BATTLE;
    assign countdown = 2'd0;
    assign cursor_p1 = 2'd0;
    assign cursor_p2 = 2'd0;
    assign ready = 2'b00;
    assign result_cursor = RES_REMATCH;
    assign resolve_map = 1'b0;
    assign resolve_class = 1'b0;

    always_ff @(posedge clk) begin
        new_match <= 1'b0;
        if (reset || clear_match) begin
            screen <= SCR_BATTLE;
            started <= 1'b0;
        end else if (!started) begin
            started <= 1'b1;
            new_match <= 1'b1;
        end else if (tick) begin
            // Sample only on tick: keys_pressed is cleared right after it,
            // and match_over is stale in the clock that follows new_match.
            case (screen)
                SCR_BATTLE:
                    if (match_over)         screen <= SCR_RESULT;
                    else if (pause_pressed) screen <= SCR_PAUSE;
                SCR_PAUSE:
                    if (pause_pressed)      screen <= SCR_BATTLE;
                SCR_RESULT:
                    if (keys_pressed[K_SHOOT] || keys_pressed[6 + K_SHOOT]) begin
                        screen <= SCR_BATTLE;
                        new_match <= 1'b1;
                    end
                default: screen <= SCR_BATTLE;
            endcase
        end
    end
endmodule
