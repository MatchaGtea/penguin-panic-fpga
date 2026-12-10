// Shared constants for every Penguin Panic module.
// Owner: lead (Pannatorn). Friends may READ this file but must not edit it.
//
// Use it inside a module body:   import penguin_pkg::*;
package penguin_pkg;
    // ---- Video ----------------------------------------------------------
    localparam int H_VISIBLE = 640, H_TOTAL = 800;
    localparam int V_VISIBLE = 480, V_TOTAL = 525;
    // Every *_video module must output the colour of pixel (h, v) exactly
    // VIDEO_LATENCY clocks after h, v were presented to it.
    localparam int VIDEO_LATENCY = 2;

    // ---- World ----------------------------------------------------------
    localparam int PLAYER_W = 32, PLAYER_H = 40;   // pixels
    localparam int MAX_PLATFORMS = 12;
    localparam int SLOTS_PER_PLAYER = 4;
    localparam int MAX_SHOTS = 8;                  // slots 0..3 P1, 4..7 P2
    localparam int LIVES_START = 3;
    localparam int PERCENT_MAX = 180;

    // ---- Keys: index inside one player's 6-bit group ---------------------
    // keys_held / keys_pressed are 12 bits: [5:0] = P1, [11:6] = P2
    localparam int K_LEFT = 0, K_RIGHT = 1, K_UP = 2, K_DOWN = 3;
    localparam int K_SHOOT = 4, K_DASH = 5;

    // ---- Screens (screen_fsm) --------------------------------------------
    localparam logic [2:0] SCR_TITLE = 3'd0, SCR_MAP_VOTE = 3'd1,
                           SCR_CHAR_SELECT = 3'd2, SCR_COUNTDOWN = 3'd3,
                           SCR_BATTLE = 3'd4, SCR_PAUSE = 3'd5,
                           SCR_RESULT = 3'd6, SCR_HOW_TO = 3'd7;

    // ---- Result screen cursor --------------------------------------------
    localparam logic [1:0] RES_REMATCH = 2'd0, RES_CHOOSE_AGAIN = 2'd1,
                           RES_TITLE = 2'd2;

    // ---- Pause menu cursor (shares the result_cursor port) -----------------
    localparam logic [1:0] PAUSE_RESUME = 2'd0, PAUSE_RESTART = 2'd1,
                           PAUSE_MAP = 2'd2, PAUSE_TITLE = 2'd3;

    // ---- Battle banners (match_events -> menu_video) -----------------------
    localparam logic [3:0] BAN_NONE = 4'd0, BAN_RING_OUT_P1 = 4'd1,
                           BAN_RING_OUT_P2 = 4'd2, BAN_SUDDEN = 4'd3,
                           BAN_LOW_GRAVITY = 4'd4, BAN_ORCA = 4'd5,
                           BAN_BLIZZARD_L = 4'd6, BAN_BLIZZARD_R = 4'd7,
                           BAN_GOLD = 4'd8, BAN_CRACK = 4'd9;
    // Polar surprises (match_events), the order of the browser game's list.
    localparam logic [2:0] EV_ORCA = 3'd0, EV_BLIZZARD = 3'd1, EV_GOLD = 3'd2,
                           EV_CRACK = 3'd3, EV_LOW_GRAVITY = 3'd4;

    // ---- Maps and classes -------------------------------------------------
    localparam logic [1:0] MAP_SHIPWRECK = 2'd0, MAP_STONE_FLOE = 2'd1,
                           MAP_ICE_CAVERN = 2'd2;
    localparam logic [1:0] CLS_AGILE = 2'd0, CLS_HEAVY = 2'd1,
                           CLS_HIGH_JUMPER = 2'd2;

    // ---- Weapons (3-bit id) ----------------------------------------------
    localparam logic [2:0] W_PULSE = 3'd0, W_RAPID = 3'd1, W_HEAVY = 3'd2,
                           W_RAIL = 3'd3, W_LAUNCHER = 3'd4, W_MACHINE = 3'd5,
                           W_SHOTGUN = 3'd6, W_SNOWBALL = 3'd7;

    // ---- Penguin animation state (arena_game -> arena_video) --------------
    localparam logic [2:0] ANIM_IDLE = 3'd0, ANIM_RUN = 3'd1, ANIM_JUMP = 3'd2,
                           ANIM_FALL = 3'd3, ANIM_SLIDE = 3'd4, ANIM_DASH = 3'd5,
                           ANIM_SLAM = 3'd6, ANIM_GLIDE = 3'd7;

    // ---- Match result ------------------------------------------------------
    localparam logic [1:0] WIN_NONE = 2'd0, WIN_P1 = 2'd1, WIN_P2 = 2'd2,
                           WIN_DRAW = 2'd3;
endpackage
