// Title, How to Play, map vote, character select, countdown, pause and result screens.
// Owner: Pinyapad.
module menu_video (
    input  wire        clk,
    input  wire        tick,
    input  wire [9:0]  h, v,
    input  wire [2:0]  screen,          // penguin_pkg::SCR_*
    input  wire [1:0]  countdown,
    input  wire [1:0]  cursor_p1, cursor_p2,
    input  wire [1:0]  ready,
    input  wire [1:0]  result_cursor,   // also the pause cursor (PAUSE_*), the title cursor
                                        // (0 PLAY, 1 HOW TO PLAY) and, on How to Play, bit 0 = page
    input  wire [3:0]  banner,          // BAN_*, drawn over the battle
    input  wire [1:0]  map_id,
    input  wire [1:0]  class_p1, class_p2,
    input  wire [1:0]  winner,
    input  wire [3:0]  p_lives,         // {P2, P1}, for the result screen
    output logic       menu_on,         // 1 = this pixel belongs to a menu
    output logic [11:0] rgb
);
    import penguin_pkg::*;

    localparam logic [11:0] WHITE = 12'heff, ICE = 12'h9df,
        CYAN = 12'h5ef, CORAL = 12'hf75, GOLD = 12'hfd5, GREEN = 12'h4d6,
        PANEL = 12'h012, INSET = 12'h123, EDGE = 12'h345, DARK = 12'h001;

    wire [8:0] x = h[9:1], y = v[9:1];
    wire visible = x < 9'd320 && y < 9'd240;

    function automatic logic in_rect(
        input logic [8:0] px, py, left, top, width, height
    );
        in_rect = px >= left && px < left + width && py >= top && py < top + height;
    endfunction

    function automatic [11:0] panel(
        input logic [8:0] px, py, left, top, width, height,
        input logic [11:0] outline, fill
    );
        panel = px == left || px == left + width - 9'd1 ||
                py == top || py == top + height - 9'd1 ? outline : fill;
    endfunction

    // Text runs are right-aligned byte strings. Scale is log2 of the glyph size
    // multiplier, so both font coordinates come from shifts and bit slices.
    typedef struct packed {
        logic [8:0] left, top;
        logic [1:0] scale;
        logic [4:0] length;
        logic [159:0] message;
        logic [11:0] color;
    } text_run_t;

    function automatic text_run_t line(
        input logic [8:0] left, top, input logic [1:0] scale,
        input logic [4:0] length, input logic [159:0] message,
        input logic [11:0] color
    );
        line = {left, top, scale, length, message, color};
    endfunction

    function automatic text_run_t centered(
        input logic [8:0] center, top, input logic [1:0] scale,
        input logic [4:0] length, input logic [159:0] message,
        input logic [11:0] color
    );
        centered = line(center - ({2'b00, length, 2'b00} << scale),
                        top, scale, length, message, color);
    endfunction

    function automatic [79:0] map_name(input logic [1:0] id);
        case (id)
            MAP_STONE_FLOE: map_name = "STONE FLOE";
            MAP_ICE_CAVERN: map_name = "ICE CAVERN";
            default:        map_name = "SHIPWRECK";
        endcase
    endfunction

    function automatic [4:0] map_length(input logic [1:0] id);
        map_length = id == MAP_STONE_FLOE || id == MAP_ICE_CAVERN ? 5'd10 : 5'd9;
    endfunction

    function automatic [87:0] class_name(input logic [1:0] id);
        case (id)
            CLS_HEAVY:       class_name = "HEAVY";
            CLS_HIGH_JUMPER: class_name = "HIGH JUMPER";
            default:         class_name = "AGILE";
        endcase
    endfunction

    function automatic [4:0] class_length(input logic [1:0] id);
        class_length = id == CLS_HIGH_JUMPER ? 5'd11 : 5'd5;
    endfunction

    logic [2:0] blink_frames = 3'd0;        // ring-out banner flash
    always_ff @(posedge clk) if (tick) blink_frames <= blink_frames + 3'd1;

    // The three map and result cards use the same columns.
    wire [1:0] card = x < 9'd114 ? 2'd0 : x < 9'd216 ? 2'd1 : 2'd2;
    wire [8:0] card_left = card == 2'd0 ? 9'd12 : card == 2'd1 ? 9'd114 : 9'd216;
    wire [8:0] card_x = x - card_left;
    wire card_p1 = cursor_p1 == card, card_p2 = cursor_p2 == card;
    wire [11:0] card_team = card_p1 && (!card_p2 || card_x < 9'd46) ? CYAN :
                            card_p2 ? CORAL : EDGE;
    wire [7:0] stage_digit = "1" + {6'b0, card};

    // During character select the live cursors drive the large art and stats.
    wire char_right = x >= 9'd160;
    wire [1:0] char_id = char_right ? cursor_p2 : cursor_p1;
    wire [8:0] side_left = char_right ? 9'd210 : 9'd6;
    wire [8:0] side_mid = side_left + 9'd52;
    wire [8:0] portrait_left = side_left + 9'd20;
    wire [11:0] side_team = char_right ? CORAL : CYAN;
    wire [1:0] tile = x < 9'd145 ? 2'd0 : x < 9'd180 ? 2'd1 : 2'd2;
    wire [8:0] tile_left = tile == 2'd0 ? 9'd111 : tile == 2'd1 ? 9'd146 : 9'd181;
    wire [8:0] tile_x = x - tile_left;
    wire tile_p1 = cursor_p1 == tile, tile_p2 = cursor_p2 == tile;
    wire [11:0] tile_team = tile_p1 && (!tile_p2 || tile_x < 9'd14) ? CYAN :
                            tile_p2 ? CORAL : EDGE;

    wire [95:0] skill = char_id == CLS_HEAVY ? "IN AIR: SLAM" :
                         char_id == CLS_HIGH_JUMPER ? "X2 GALE FLAP" : "*+SHIFT SNOW";
    wire [2:0] speed_score = char_id == CLS_HEAVY ? 3'd2 : char_id == CLS_HIGH_JUMPER ? 3'd3 : 3'd5;
    wire [2:0] jump_score = char_id == CLS_HEAVY ? 3'd2 : char_id == CLS_HIGH_JUMPER ? 3'd5 : 3'd3;
    wire [2:0] weight_score = char_id == CLS_HEAVY ? 3'd5 : 3'd2;
    wire [2:0] stat_score = y < 9'd126 ? speed_score : y < 9'd140 ? jump_score : weight_score;
    wire [8:0] stat_top = y < 9'd126 ? 9'd114 : y < 9'd140 ? 9'd128 : 9'd142;
    wire [23:0] stat_name = y < 9'd126 ? "SPD" : y < 9'd140 ? "JMP" : "WT ";
    wire result_right_player = y >= 9'd114;
    wire [1:0] result_lives = result_right_player ? p_lives[3:2] : p_lives[1:0];
    wire [1:0] result_class = result_right_player ? class_p2 : class_p1;
    wire [8:0] result_name_y = result_right_player ? 9'd119 : 9'd86;
    wire [8:0] lives_top = result_name_y + 9'd13;
    wire [11:0] player_color = result_right_player ? CORAL : CYAN;
    wire [11:0] result_team = winner == WIN_P1 ? CYAN : winner == WIN_P2 ? CORAL : GOLD;
    wire [7:0] lives_digit = "0" + {6'b0, result_lives};

    // Pause menu: four buttons, 18 high, every 23 rows from y = 82.
    wire [1:0] pause_row = y < 9'd103 ? 2'd0 : y < 9'd126 ? 2'd1 : y < 9'd149 ? 2'd2 : 2'd3;
    wire [8:0] pause_top = pause_row == 2'd0 ? 9'd82 : pause_row == 2'd1 ? 9'd105 :
                           pause_row == 2'd2 ? 9'd128 : 9'd151;
    wire pause_sel = pause_row == result_cursor;

    // Title menu: two buttons like the pause menu (18 high, 23 apart from y = 146),
    // then a hint plate underneath. The picture above ends at y = 136.
    wire title_row = y >= 9'd167;
    wire [8:0] title_top = title_row ? 9'd169 : 9'd146;
    wire title_sel = result_cursor == {1'b0, title_row};
    wire title_button = in_rect(x, y, 9'd94, title_top, 9'd132, 9'd18);
    wire title_hint = in_rect(x, y, 9'd76, 9'd194, 9'd168, 9'd15);

    // How to Play: bit 0 of the shared cursor is the page.
    wire howto_page = result_cursor[0];

    // Battle banners: one title line, plus a second line for the alerts.
    wire banner_alert = banner >= BAN_SUDDEN;
    wire [11:0] banner_color = banner == BAN_RING_OUT_P1 ? CYAN :
                               banner == BAN_RING_OUT_P2 ? CORAL :
                               banner == BAN_SUDDEN ? 12'hf45 :
                               banner == BAN_ORCA ? 12'h5ef :
                               banner == BAN_BLIZZARD_L || banner == BAN_BLIZZARD_R ? 12'hbdf :
                               banner == BAN_GOLD ? 12'hfd5 :
                               banner == BAN_CRACK ? 12'hf75 : 12'h8fb;
    wire [7:0] count_digit = "0" + {6'b0, countdown};

    // Retain only one win pose per class and team in a compact Result ROM.
    // Transparent pixels fall through to the scenic backdrop.
    wire draw_result = winner == WIN_DRAW;
    wire podium_p2 = winner == WIN_P2 || (draw_result && x >= 9'd261);
    wire [1:0] podium_class = podium_p2 ? class_p2 : class_p1;
    wire [1:0] pose_class = podium_class == 2'd3 ? CLS_AGILE : podium_class;
    wire [8:0] pose_left = draw_result ? (podium_p2 ? 9'd264 : 9'd226) : 9'd229;
    wire [8:0] pose_top = draw_result ? 9'd130 : 9'd100;
    wire [8:0] pose_size = draw_result ? 9'd32 : 9'd64;
    wire podium_on = screen == SCR_RESULT && winner != WIN_NONE &&
                     in_rect(x, y, pose_left, pose_top, pose_size, pose_size);
    wire [8:0] pose_dx = x - pose_left, pose_dy = y - pose_top;
    wire [4:0] pose_col = draw_result ? pose_dx[4:0] : pose_dx[5:1];
    wire [4:0] pose_row = draw_result ? pose_dy[4:0] : pose_dy[5:1];
    wire [4:0] pose_u = podium_p2 ? 5'd31 - pose_col : pose_col;
    (* rom_style = "block" *) logic [5:0] podium_image [0:6143];
    logic [11:0] podium_palette [0:63];
    initial $readmemh("podium.mem", podium_image);
    initial $readmemh("podium_pal.mem", podium_palette);

    logic podium_on_q;
    logic [5:0] podium_index;
    always_ff @(posedge clk) begin
        podium_on_q <= podium_on;
        if (podium_on)
            podium_index <= podium_image[{pose_class, podium_p2, pose_row, pose_u}];
    end

    logic base_on, scenic_on, art_on, tile_on;
    logic [11:0] base_color;
    logic [1:0] art_kind, art_id;
    logic [7:0] art_x, art_y;
    text_run_t text_run;

    // Resolve each screen into neutral surfaces, one text run and picture
    // addresses. The second pipeline stage applies the ROM transparency.
    always_comb begin
        base_on = 1'b0;
        base_color = DARK;
        scenic_on = 1'b0;
        art_on = 1'b0;
        art_kind = 2'd0;
        // Between panels, enlarge the existing 80 x 60 stage thumbnail
        // to the 320 x 240 menu. Foreground pictures reuse this read port.
        art_id = screen == SCR_MAP_VOTE ? cursor_p1 : map_id;
        art_x = {1'b0, h[9:3]};
        art_y = {1'b0, v[9:3]};
        tile_on = 1'b0;
        text_run = '0;

        case (screen)
            SCR_TITLE: begin
                base_on = 1'b1;
                if (in_rect(x, y, 9'd66, 9'd4, 9'd188, 9'd132)) begin
                    art_on = 1'b1;
                    art_kind = 2'd2;
                    art_x = 8'(x - 9'd66);
                    art_y = 8'(y - 9'd4);
                end
                if (title_button) begin
                    base_color = panel(x, y, 9'd94, title_top, 9'd132, 9'd18,
                                       title_sel ? WHITE : EDGE, title_sel ? CYAN : INSET);
                    if (title_row)
                        text_run = centered(9'd160, title_top + 9'd5, 2'd0, 5'd11, "HOW TO PLAY",
                                            title_sel ? PANEL : WHITE);
                    else
                        text_run = centered(9'd160, title_top + 9'd5, 2'd0, 5'd4, "PLAY",
                                            title_sel ? PANEL : WHITE);
                end else if (title_hint) begin
                    base_color = panel(x, y, 9'd76, 9'd194, 9'd168, 9'd15, EDGE, PANEL);
                    text_run = centered(9'd160, 9'd198, 2'd0, 5'd18, "W/S PICK  SHIFT OK", ICE);
                end
            end
            SCR_HOW_TO: begin
                base_on = 1'b1;
                base_color = y == 9'd25 || y == 9'd218 || (y == (howto_page ? 9'd108 : 9'd106) && x >= 9'd24 && x < 9'd296) ? EDGE : PANEL;
                if (y < 9'd24) begin
                    text_run = centered(9'd160, 9'd6, 2'd1, 5'd17 - {4'b0, howto_page}, howto_page ? "GUNS & SURPRISES" : "CONTROLS & SKILLS", CYAN);
                end else if (y >= 9'd226) begin
                    text_run = x < 9'd160 ? line(9'd12, 9'd226, 2'd0, 5'd14, "SHIFT/ESC BACK", WHITE) :
                                            line(9'd236, 9'd226, 2'd0, 5'd9, howto_page ? "2/2 <A D>" : "1/2 <A D>", GOLD);
                end else if (!howto_page) begin
                    // Page 1: P1 keys left, P2 keys right, then the class skills.
                    if (y >= 9'd32 && y < 9'd40)
                        text_run = x < 9'd160 ? line(9'd32, 9'd32, 2'd0, 5'd11, "P1 KEYBOARD", CYAN) :
                                                line(9'd192, 9'd32, 2'd0, 5'd11, "P2 KEYBOARD", CORAL);
                    else if (y >= 9'd44 && y < 9'd52)
                        text_run = x < 9'd160 ? line(9'd32, 9'd44, 2'd0, 5'd11, "A/D    MOVE", WHITE) :
                                                line(9'd192, 9'd44, 2'd0, 5'd11, "< >    MOVE", WHITE);
                    else if (y >= 9'd56 && y < 9'd64)
                        text_run = x < 9'd160 ? line(9'd32, 9'd56, 2'd0, 5'd11, "W      JUMP", WHITE) :
                                                line(9'd192, 9'd56, 2'd0, 5'd11, "UP     JUMP", WHITE);
                    else if (y >= 9'd68 && y < 9'd76)
                        text_run = x < 9'd160 ? line(9'd32, 9'd68, 2'd0, 5'd11, "S      DROP", WHITE) :
                                                line(9'd192, 9'd68, 2'd0, 5'd11, "DOWN   DROP", WHITE);
                    else if (y >= 9'd80 && y < 9'd88)
                        text_run = x < 9'd160 ? line(9'd32, 9'd80, 2'd0, 5'd12, "LSHIFT SHOOT", WHITE) :
                                                line(9'd192, 9'd80, 2'd0, 5'd12, "RSHIFT SHOOT", WHITE);
                    else if (y >= 9'd92 && y < 9'd100)
                        text_run = x < 9'd160 ? line(9'd32, 9'd92, 2'd0, 5'd11, "LCTRL  DASH", WHITE) :
                                                line(9'd192, 9'd92, 2'd0, 5'd11, "RCTRL  DASH", WHITE);
                    else if (y >= 9'd111 && y < 9'd119)
                        text_run = centered(9'd160, 9'd111, 2'd0, 5'd18, "S+CTRL BELLY SLIDE", ICE);
                    else if (y >= 9'd126 && y < 9'd134)
                        text_run = x < 9'd124 ? line(9'd32, 9'd126, 2'd0, 5'd5, "AGILE", GOLD) :
                                                line(9'd128, 9'd126, 2'd0, 5'd16, "S+SHIFT SNOWBALL", WHITE);
                    else if (y >= 9'd138 && y < 9'd146)
                        text_run = x < 9'd124 ? line(9'd32, 9'd138, 2'd0, 5'd5, "HEAVY", GOLD) :
                                                line(9'd128, 9'd138, 2'd0, 5'd18, "S+CTRL IN AIR SLAM", WHITE);
                    else if (y >= 9'd150 && y < 9'd158)
                        text_run = x < 9'd124 ? line(9'd32, 9'd150, 2'd0, 5'd11, "HIGH JUMPER", GOLD) :
                                                line(9'd128, 9'd150, 2'd0, 5'd14, "W AGAIN = FLAP", WHITE);
                    else if (y >= 9'd162 && y < 9'd170)
                        text_run = line(9'd128, 9'd162, 2'd0, 5'd17, "THEN HOLD = GLIDE", WHITE);
                    else if (y >= 9'd190 && y < 9'd198)
                        text_run = centered(9'd160, 9'd190, 2'd0, 5'd19, "KNOCK THE RIVAL OFF", CORAL);
                    else if (y >= 9'd202 && y < 9'd210)
                        text_run = centered(9'd160, 9'd202, 2'd0, 5'd16, "THE ICE. 3 LIVES", CORAL);
                end else begin
                    // Page 2: crate guns, then the surprises and Sudden Death.
                    if (y >= 9'd32 && y < 9'd40)
                        text_run = centered(9'd160, 9'd32, 2'd0, 5'd16, "CRATES GIVE GUNS", GOLD);
                    else if (y >= 9'd44 && y < 9'd52)
                        text_run = x < 9'd160 ? line(9'd32, 9'd44, 2'd0, 5'd5, "RAPID", WHITE) :
                                                line(9'd192, 9'd44, 2'd0, 5'd8, "LAUNCHER", WHITE);
                    else if (y >= 9'd56 && y < 9'd64)
                        text_run = x < 9'd160 ? line(9'd32, 9'd56, 2'd0, 5'd5, "HEAVY", WHITE) :
                                                line(9'd192, 9'd56, 2'd0, 5'd11, "MACHINE GUN", WHITE);
                    else if (y >= 9'd68 && y < 9'd76)
                        text_run = x < 9'd160 ? line(9'd32, 9'd68, 2'd0, 5'd4, "RAIL", WHITE) :
                                                line(9'd192, 9'd68, 2'd0, 5'd7, "SHOTGUN", WHITE);
                    else if (y >= 9'd84 && y < 9'd92)
                        text_run = centered(9'd160, 9'd84, 2'd0, 5'd16, "PULSE: UNLIMITED", ICE);
                    else if (y >= 9'd96 && y < 9'd104)
                        text_run = centered(9'd160, 9'd96, 2'd0, 5'd19, "BACK WHEN AMMO ENDS", ICE);
                    else if (y >= 9'd116 && y < 9'd124)
                        text_run = centered(9'd160, 9'd116, 2'd0, 5'd16, "RANDOM SURPRISES", CORAL);
                    else if (y >= 9'd128 && y < 9'd136)
                        text_run = x < 9'd160 ? line(9'd32, 9'd128, 2'd0, 5'd11, "ORCA AMBUSH", CYAN) :
                                                line(9'd192, 9'd128, 2'd0, 5'd13, "BLIZZARD GUST", CYAN);
                    else if (y >= 9'd140 && y < 9'd148)
                        text_run = x < 9'd160 ? line(9'd32, 9'd140, 2'd0, 5'd12, "CRACKING ICE", CYAN) :
                                                line(9'd192, 9'd140, 2'd0, 5'd11, "LOW GRAVITY", CYAN);
                    else if (y >= 9'd152 && y < 9'd160)
                        text_run = x < 9'd160 ? line(9'd32, 9'd152, 2'd0, 5'd11, "GOLDEN FISH", GOLD) :
                                                line(9'd192, 9'd152, 2'd0, 5'd13, "8S OVERCHARGE", GOLD);
                    else if (y >= 9'd178 && y < 9'd186)
                        text_run = centered(9'd160, 9'd178, 2'd0, 5'd12, "SUDDEN DEATH", 12'hf45);
                    else if (y >= 9'd190 && y < 9'd198)
                        text_run = centered(9'd160, 9'd190, 2'd0, 5'd17, "BOTH ON LAST LIFE", WHITE);
                    else if (y >= 9'd202 && y < 9'd210)
                        text_run = centered(9'd160, 9'd202, 2'd0, 5'd18, "100% KB  CRATES X2", ICE);
                end
            end
            SCR_MAP_VOTE: begin
                base_on = 1'b1;
                scenic_on = y < 9'd188;
                base_color = y == 9'd188 ? EDGE : PANEL;
                if (y < 9'd25)
                    text_run = centered(9'd160, 9'd7, 2'd1, 5'd8, "MAP VOTE", CYAN);
                else if (y < 9'd42)
                    text_run = centered(9'd160, 9'd29, 2'd0, 5'd16, "VOTE FOR A STAGE", ICE);
                else if (in_rect(x, y, card_left, 9'd42, 9'd92, 9'd138)) begin
                    scenic_on = 1'b0;
                    base_color = panel(x, y, card_left, 9'd42, 9'd92, 9'd138, card_team, PANEL);
                    if (y < 9'd60) begin
                        text_run = centered(card_left + 9'd46, 9'd49, 2'd0, 5'd7,
                                            {"STAGE ", stage_digit}, ICE);
                    end else if (y < 9'd72) begin
                        text_run = centered(card_left + 9'd46, 9'd61, 2'd0, map_length(card),
                                            map_name(card), WHITE);
                    end else if (in_rect(x, y, card_left + 9'd6, 9'd72, 9'd80, 9'd60)) begin
                        art_on = 1'b1;
                        art_id = card;
                        art_x = 8'(card_x - 9'd6);
                        art_y = 8'(y - 9'd72);
                    end else if (in_rect(x, y, card_left + 9'd5, 9'd136, 9'd82, 9'd16)) begin
                        base_color = panel(x, y, card_left + 9'd5, 9'd136, 9'd82, 9'd16, EDGE, INSET);
                        case (card)
                            MAP_STONE_FLOE: text_run = centered(card_left + 9'd46, 9'd140, 2'd0, 5'd9, "PUSH FLOE", GOLD);
                            MAP_ICE_CAVERN: text_run = centered(card_left + 9'd46, 9'd140, 2'd0, 5'd9, "ICE FALLS", ICE);
                            default:        text_run = centered(card_left + 9'd46, 9'd140, 2'd0, 5'd8, "ICE DECK", ICE);
                        endcase
                    end else if (y >= 9'd154 && y < 9'd176) begin
                        if (card_x < 9'd46 && card_p1) begin
                            if (y < 9'd164)
                                text_run = centered(card_left + 9'd25, 9'd155, 2'd0, 5'd2, "P1", CYAN);
                            else if (ready[0])
                                text_run = centered(card_left + 9'd25, 9'd165, 2'd0, 5'd5, "READY", CYAN);
                            else
                                text_run = centered(card_left + 9'd25, 9'd165, 2'd0, 5'd1, "*", CYAN);
                        end else if (card_x >= 9'd46 && card_p2) begin
                            if (y < 9'd164)
                                text_run = centered(card_left + 9'd68, 9'd155, 2'd0, 5'd2, "P2", CORAL);
                            else if (ready[1])
                                text_run = centered(card_left + 9'd68, 9'd165, 2'd0, 5'd5, "READY", CORAL);
                            else
                                text_run = centered(card_left + 9'd68, 9'd165, 2'd0, 5'd1, "*", CORAL);
                        end
                    end
                end else if (y >= 9'd193 && y < 9'd201) begin
                    if (ready != 2'b11)
                        text_run = centered(9'd160, 9'd193, 2'd0, 5'd20, "BOTH PLAYERS CONFIRM", WHITE);
                    else if (cursor_p1 == cursor_p2 && cursor_p1 != 2'd3)
                        text_run = centered(9'd160, 9'd193, 2'd0, 5'd13, "SAME MAP VOTE", GOLD);
                    else
                        text_run = centered(9'd160, 9'd193, 2'd0, 5'd12, "VOTES LOCKED", WHITE);
                end else if (y >= 9'd219) begin
                    text_run = x < 9'd160 ? line(9'd12, 9'd223, 2'd0, 5'd12, "P1 A/D+SHIFT", CYAN) :
                                            line(9'd212, 9'd223, 2'd0, 5'd12, "P2 < >+SHIFT", CORAL);
                end
            end
            SCR_CHAR_SELECT: begin
                base_on = 1'b1;
                scenic_on = y < 9'd194;
                base_color = y == 9'd194 ? EDGE : PANEL;
                if (in_rect(x, y, portrait_left - 9'd1, 9'd23, 9'd66, 9'd66)) begin
                    scenic_on = 1'b0;
                    base_color = panel(x, y, portrait_left - 9'd1, 9'd23, 9'd66, 9'd66, side_team, PANEL);
                    if (in_rect(x, y, portrait_left, 9'd24, 9'd64, 9'd64)) begin
                        art_on = 1'b1;
                        art_kind = 2'd1;
                        art_id = char_id;
                        art_x = char_right ? 8'd63 - 8'(x - portrait_left) :
                                             8'(x - portrait_left);
                        art_y = 8'(y - 9'd24);
                    end
                end else if (in_rect(x, y, side_left, 9'd99, 9'd104, 9'd91)) begin
                    scenic_on = 1'b0;
                    base_color = panel(x, y, side_left, 9'd99, 9'd104, 9'd91, side_team, PANEL);
                    if (y < 9'd113) begin
                        text_run = centered(side_mid, 9'd102, 2'd0, 5'd12, "STATS&SKILLS", side_team);
                    end else if (y < 9'd152) begin
                        text_run = line(side_left + 9'd5, stat_top, 2'd0, 5'd3, stat_name, ICE);
                        for (int i = 0; i < 5; i++) begin
                            if (in_rect(x, y, side_left + 9'd36 + 9'(i * 12), stat_top, 9'd10, 9'd7))
                                base_color = i < int'(stat_score) ? side_team : EDGE;
                        end
                    end else if (y < 9'd171) begin
                        text_run = centered(side_mid, 9'd158, 2'd0, 5'd12, skill, WHITE);
                    end else begin
                        text_run = centered(side_mid, 9'd175, 2'd0, 5'd12, "*+CTRL SLIDE", ICE);
                    end
                end else if (in_rect(x, y, 9'd119, 9'd38, 9'd82, 9'd62)) begin
                    scenic_on = 1'b0;
                    base_color = panel(x, y, 9'd119, 9'd38, 9'd82, 9'd62, GOLD, PANEL);
                    if (in_rect(x, y, 9'd120, 9'd39, 9'd80, 9'd60)) begin
                        art_on = 1'b1;
                        art_id = map_id;
                        art_x = 8'(x - 9'd120);
                        art_y = 8'(y - 9'd39);
                    end
                end else if (in_rect(x, y, tile_left, 9'd123, 9'd28, 9'd28)) begin
                    scenic_on = 1'b0;
                    base_color = PANEL;
                    tile_on = 1'b1;
                end else if ((x == tile_left - 9'd1 || x == tile_left + 9'd28) &&
                             y >= 9'd122 && y <= 9'd151) begin
                    scenic_on = 1'b0;
                    base_color = tile_team;
                end else if (tile_x < 9'd28 && (y == 9'd122 || y == 9'd151)) begin
                    scenic_on = 1'b0;
                    base_color = tile_team;
                end else if (y >= 9'd199 && y < 9'd215) begin
                    text_run = centered(9'd160, 9'd199, 2'd1, 5'd16, "CHARACTER SELECT", CYAN);
                end else if (y >= 9'd219) begin
                    // One row per team, like the map vote, so nothing touches the bottom edge.
                    text_run = x < 9'd160 ? line(9'd12, 9'd223, 2'd0, 5'd12, "P1 A/D+SHIFT", CYAN) :
                                            line(9'd212, 9'd223, 2'd0, 5'd12, "P2 < >+SHIFT", CORAL);
                end else if (x >= 9'd110 && x < 9'd210) begin
                    if (y < 9'd25)
                        text_run = centered(9'd160, 9'd6, 2'd1, 5'd2, "VS", ICE);
                    else if (y < 9'd38)
                        text_run = centered(9'd160, 9'd28, 2'd0, 5'd5, "STAGE", ICE);
                    else if (y < 9'd113)
                        text_run = centered(9'd160, 9'd103, 2'd0, map_length(map_id), map_name(map_id), GOLD);
                    else if (y < 9'd122 && tile_x < 9'd28 && tile_p1)
                        text_run = centered(tile_left + 9'd14, 9'd114, 2'd0, 5'd2, "P1", CYAN);
                    else if (y >= 9'd152 && y < 9'd162 && tile_x < 9'd28 && tile_p2)
                        text_run = centered(tile_left + 9'd14, 9'd153, 2'd0, 5'd2, "P2", CORAL);
                    else if (y >= 9'd164 && y < 9'd185) begin
                        if (y < 9'd175 && ready[0])
                            text_run = centered(9'd160, 9'd165, 2'd0, 5'd8, "P1 READY", CYAN);
                        else if (y >= 9'd175 && ready[1])
                            text_run = centered(9'd160, 9'd176, 2'd0, 5'd8, "P2 READY", CORAL);
                    end
                end else if (y < 9'd23) begin
                    text_run = centered(side_mid, 9'd10, 2'd0, 5'd2, char_right ? "P2" : "P1", side_team);
                end else if (y >= 9'd90 && y < 9'd98) begin
                    text_run = centered(side_mid, 9'd90, 2'd0, class_length(char_id), class_name(char_id), WHITE);
                end
            end
            SCR_COUNTDOWN: begin
                // Dark plate so the small label reads over any map.
                if (in_rect(x, y, 9'd112, 9'd137, 9'd96, 9'd14)) begin
                    base_on = 1'b1;
                    base_color = panel(x, y, 9'd112, 9'd137, 9'd96, 9'd14, CYAN, PANEL);
                end
                if (y < 9'd139) begin
                    if (countdown == 2'd0)
                        text_run = centered(9'd160, 9'd72, 2'd3, 5'd3, "GO!", CYAN);
                    else
                        text_run = centered(9'd160, 9'd72, 2'd3, 5'd1, count_digit, GOLD);
                end else begin
                    text_run = centered(9'd160, 9'd140, 2'd0, 5'd10, "GET READY!", CYAN);
                end
            end
            SCR_BATTLE: begin
                if ((banner == BAN_RING_OUT_P1 || banner == BAN_RING_OUT_P2) &&
                    y >= 9'd46 && y < 9'd70) begin
                    // Full-width strip, team-coloured edges, large flashing text.
                    base_on = 1'b1;
                    base_color = y < 9'd48 || y >= 9'd68 ? banner_color : DARK;
                    text_run = centered(9'd160, 9'd50, 2'd1, 5'd12,
                                        banner == BAN_RING_OUT_P1 ? "P1 RING-OUT!" : "P2 RING-OUT!",
                                        blink_frames[2] ? WHITE : banner_color);
                end else if (banner_alert &&
                    in_rect(x, y, 9'd72, 9'd44, 9'd176, banner_alert ? 9'd28 : 9'd17)) begin
                    base_on = 1'b1;
                    base_color = panel(x, y, 9'd72, 9'd44, 9'd176, banner_alert ? 9'd28 : 9'd17,
                                       banner_color, PANEL);
                    if (y < 9'd58) begin
                        case (banner)
                            BAN_RING_OUT_P1: text_run = centered(9'd160, 9'd49, 2'd0, 5'd12, "P1 RING-OUT!", CYAN);
                            BAN_RING_OUT_P2: text_run = centered(9'd160, 9'd49, 2'd0, 5'd12, "P2 RING-OUT!", CORAL);
                            BAN_SUDDEN:      text_run = centered(9'd160, 9'd49, 2'd0, 5'd16, "! SUDDEN DEATH !", banner_color);
                            BAN_ORCA:        text_run = centered(9'd160, 9'd49, 2'd0, 5'd15, "! ORCA AMBUSH !", banner_color);
                            BAN_BLIZZARD_L,
                            BAN_BLIZZARD_R:  text_run = centered(9'd160, 9'd49, 2'd0, 5'd17, "! BLIZZARD GUST !", banner_color);
                            BAN_GOLD:        text_run = centered(9'd160, 9'd49, 2'd0, 5'd15, "! GOLDEN FISH !", banner_color);
                            BAN_CRACK:       text_run = centered(9'd160, 9'd49, 2'd0, 5'd16, "! CRACKING ICE !", banner_color);
                            default:         text_run = centered(9'd160, 9'd49, 2'd0, 5'd15, "! LOW GRAVITY !", banner_color);
                        endcase
                    end else begin
                        case (banner)
                            BAN_SUDDEN:     text_run = centered(9'd160, 9'd60, 2'd0, 5'd18, "100% KB  CRATES X2", WHITE);
                            BAN_ORCA:       text_run = centered(9'd160, 9'd60, 2'd0, 5'd20, "WATCH THE CENTER GAP", WHITE);
                            BAN_BLIZZARD_L: text_run = centered(9'd160, 9'd60, 2'd0, 5'd18, "<< POLAR WIND LEFT", WHITE);
                            BAN_BLIZZARD_R: text_run = centered(9'd160, 9'd60, 2'd0, 5'd19, "POLAR WIND RIGHT >>", WHITE);
                            BAN_GOLD:       text_run = centered(9'd160, 9'd60, 2'd0, 5'd19, "8S OVERCHARGE CRATE", WHITE);
                            BAN_CRACK:      text_run = centered(9'd160, 9'd60, 2'd0, 5'd16, "PLATFORM BREAKS!", WHITE);
                            default:        text_run = centered(9'd160, 9'd60, 2'd0, 5'd17, "AURORA: HALF PULL", WHITE);
                        endcase
                    end
                end
            end
            SCR_PAUSE: begin
                base_on = h[0] ^ v[0];
                base_color = 12'h000;
                if (in_rect(x, y, 9'd78, 9'd50, 9'd164, 9'd140)) begin
                    base_on = 1'b1;
                    base_color = panel(x, y, 9'd78, 9'd50, 9'd164, 9'd140, CYAN, PANEL);
                    if (y < 9'd78) begin
                        text_run = centered(9'd160, 9'd58, 2'd1, 5'd6, "PAUSED", WHITE);
                    end else if (in_rect(x, y, 9'd94, pause_top, 9'd132, 9'd18)) begin
                        base_color = panel(x, y, 9'd94, pause_top, 9'd132, 9'd18,
                                           pause_sel ? WHITE : EDGE, pause_sel ? CYAN : INSET);
                        case (pause_row)
                            PAUSE_RESUME:  text_run = centered(9'd160, pause_top + 9'd5, 2'd0, 5'd6, "RESUME", pause_sel ? PANEL : WHITE);
                            PAUSE_RESTART: text_run = centered(9'd160, pause_top + 9'd5, 2'd0, 5'd7, "RESTART", pause_sel ? PANEL : WHITE);
                            PAUSE_MAP:     text_run = centered(9'd160, pause_top + 9'd5, 2'd0, 5'd10, "MAP SELECT", pause_sel ? PANEL : WHITE);
                            default:       text_run = centered(9'd160, pause_top + 9'd5, 2'd0, 5'd5, "TITLE", pause_sel ? PANEL : WHITE);
                        endcase
                    end else if (y >= 9'd174) begin
                        text_run = centered(9'd160, 9'd177, 2'd0, 5'd18, "W/S PICK  SHIFT OK", ICE);
                    end
                end
            end
            SCR_RESULT: begin
                base_on = 1'b1;
                scenic_on = y < 9'd193;
                base_color = y < 9'd193 ? DARK : y < 9'd199 ? 12'h9ce : PANEL;
                if (y < 9'd24) begin
                    if (in_rect(x, y, 9'd210, 9'd8, 9'd98, 9'd15)) begin
                        scenic_on = 1'b0;
                        base_color = panel(x, y, 9'd210, 9'd8, 9'd98, 9'd15, CYAN, INSET);
                        text_run = centered(9'd259, 9'd12, 2'd0, map_length(map_id), map_name(map_id), CYAN);
                    end else begin
                        text_run = line(9'd12, 9'd8, 2'd1, 5'd12, "MATCH RESULT", GOLD);
                    end
                end else if (in_rect(x, y, 9'd12, 9'd42, 9'd190, 9'd112)) begin
                    scenic_on = 1'b0;
                    base_color = panel(x, y, 9'd12, 9'd42, 9'd190, 9'd112, result_team, PANEL);
                    if (y < 9'd77) begin
                        case (winner)
                            WIN_P1: text_run = centered(9'd107, 9'd55, 2'd1, 5'd8, "P1 WINS!", CYAN);
                            WIN_P2: text_run = centered(9'd107, 9'd55, 2'd1, 5'd8, "P2 WINS!", CORAL);
                            WIN_DRAW: text_run = centered(9'd107, 9'd55, 2'd1, 5'd4, "DRAW", GOLD);
                            default: text_run = centered(9'd107, 9'd55, 2'd1, 5'd9, "GAME OVER", WHITE);
                        endcase
                    end else if (y < result_name_y + 9'd8) begin
                        if (x < 9'd48)
                            text_run = line(9'd25, result_name_y, 2'd0, 5'd2,
                                            result_right_player ? "P2" : "P1", player_color);
                        else
                            text_run = line(9'd48, result_name_y, 2'd0, class_length(result_class),
                                            class_name(result_class), ICE);
                    end else begin
                        if (result_lives == 2'd1)
                            text_run = line(9'd127, lives_top, 2'd0, 5'd6, {lives_digit, " LIFE"}, WHITE);
                        else
                            text_run = line(9'd127, lives_top, 2'd0, 5'd7, {lives_digit, " LIVES"}, WHITE);
                        for (int i = 0; i < 3; i++) begin
                            if (in_rect(x, y, 9'd48 + 9'(i * 23), lives_top, 9'd20, 9'd7))
                                base_color = i < int'(result_lives) ? GREEN : EDGE;
                        end
                    end
                    if (y == 9'd112 && x >= 9'd25 && x < 9'd187)
                        base_color = EDGE;
                end else if (in_rect(x, y, 9'd237, 9'd158, 9'd48, 9'd35)) begin
                    scenic_on = 1'b0;
                    base_color = y < 9'd163 ? WHITE : y < 9'd166 ? 12'h9ce :
                                 panel(x, y, 9'd237, 9'd158, 9'd48, 9'd35, 12'h321, 12'h854);
                end else if (in_rect(x, y, 9'd212, 9'd173, 9'd25, 9'd20) ||
                             in_rect(x, y, 9'd285, 9'd176, 9'd25, 9'd17)) begin
                    scenic_on = 1'b0;
                    base_color = (x < 9'd237 ? y < 9'd177 : y < 9'd180) ? ICE : 12'h643;
                end else if (in_rect(x, y, card_left, 9'd201, 9'd92, 9'd26)) begin
                    base_color = panel(x, y, card_left, 9'd201, 9'd92, 9'd26,
                                       result_cursor == card ? WHITE : EDGE,
                                       result_cursor == card ? CYAN : INSET);
                    case (card)
                        RES_REMATCH: text_run = centered(card_left + 9'd46, 9'd210, 2'd0, 5'd7, "REMATCH",
                                                         result_cursor == card ? PANEL : WHITE);
                        RES_CHOOSE_AGAIN:
                            text_run = centered(card_left + 9'd46, y < 9'd214 ? 9'd204 : 9'd215, 2'd0,
                                                y < 9'd214 ? 5'd6 : 5'd5, y < 9'd214 ? "CHOOSE" : "AGAIN",
                                                result_cursor == card ? PANEL : WHITE);
                        default: text_run = centered(card_left + 9'd46, 9'd210, 2'd0, 5'd5, "TITLE",
                                                     result_cursor == card ? PANEL : WHITE);
                    endcase
                end else if (y >= 9'd230) begin
                    text_run = centered(9'd160, 9'd231, 2'd0, 5'd20, "A/D SELECT  SHIFT OK", CYAN);
                end
            end
            default: ;  // Battle belongs to the world and HUD layers.
        endcase
    end

    wire [8:0] text_dx = x - text_run.left;
    wire [8:0] text_x = text_dx >> text_run.scale;
    wire [8:0] text_y = (y - text_run.top) >> text_run.scale;
    wire text_on = x >= text_run.left && y >= text_run.top &&
                   text_x < {1'b0, text_run.length, 3'b000} && text_y < 9'd8;
    wire [4:0] byte_index = text_run.length - 5'd1 - text_x[7:3];
    wire [159:0] message = text_run.message;
    wire [6:0] ascii = text_on ? message[{byte_index, 3'b000} +: 7] : 7'h20;
    wire [7:0] glyph;
    font_rom font (.clk(clk), .ascii(ascii), .row(text_y[2:0]), .bits(glyph));

    wire art_opaque, tile_opaque;
    wire [11:0] art_color, bg_color, tile_color;
    menu_art art (.clk(clk), .kind(art_kind), .index(art_id), .x(art_x), .y(art_y),
                  .opaque(art_opaque), .color(art_color),
                  .bg_x(h[9:2]), .bg_y(v[9:2]), .bg_color(bg_color));
    wire tile_right = tile_p2 && !tile_p1;
    hud_art tiles (.clk(clk), .is_weapon(1'b0), .index({1'b0, tile}), .is_p2(tile_right),
                   .x(tile_right ? 5'd27 - tile_x[4:0] : tile_x[4:0]),
                   .y(5'(y - 9'd123)), .opaque(tile_opaque), .color(tile_color));

    logic visible_q, base_on_q, title_bg_q, scenic_q, art_on_q, tile_on_q, text_on_q;
    logic countdown_q, large_text_q;
    logic [2:0] col_q, phase_q;
    logic [11:0] base_color_q, text_color_q;
    wire text_pixel = text_on_q && glyph[3'd7 - col_q];
    // Use the adjacent glyph bits for a dark edge over the moving arena.
    // For the 8x numeral, shade only the two pixels nearest the glyph.
    wire countdown_edge = text_on_q && countdown_q &&
        ((col_q != 0 && glyph[3'd0 - col_q] && (!large_text_q || phase_q < 3'd2)) ||
         (col_q != 7 && glyph[3'd6 - col_q] && (!large_text_q || phase_q >= 3'd6)));
    wire art_pixel = art_on_q && art_opaque;
    wire tile_pixel = tile_on_q && tile_opaque;
    wire podium_pixel = podium_on_q && podium_index != 6'd0;
    // Keep the scenery visible while retaining contrast for menu labels.
    wire [11:0] dim_art = {1'b0, art_color[11:9], 1'b0, art_color[7:5], 1'b0, art_color[3:1]};

    // Clock 1 captures metadata alongside the ROM reads. Clock 2 composites
    // that exact pixel; screen changes do not leak into a previous sample.
    always_ff @(posedge clk) begin
        visible_q <= visible;
        base_on_q <= base_on;
        base_color_q <= base_color;
        title_bg_q <= screen == SCR_TITLE && !title_button && !title_hint;
        scenic_q <= scenic_on;
        art_on_q <= art_on;
        tile_on_q <= tile_on;
        text_on_q <= text_on;
        col_q <= text_x[2:0];
        countdown_q <= screen == SCR_COUNTDOWN;
        large_text_q <= text_run.scale == 2'd3;
        phase_q <= text_dx[2:0];
        text_color_q <= text_run.color;

        menu_on <= visible_q && (text_pixel || countdown_edge || podium_pixel || art_pixel || tile_pixel || base_on_q);
        rgb <= text_pixel ? text_color_q : countdown_edge ? DARK :
               podium_pixel ? podium_palette[podium_index] :
               art_pixel ? art_color : tile_pixel ? tile_color :
               title_bg_q ? bg_color : scenic_q && art_opaque ? dim_art : base_color_q;
    end
endmodule
