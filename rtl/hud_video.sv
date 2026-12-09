// Lives, knockback %, weapon, ammo and dash drawn over the arena.
// Owner: Pinyapad.
module hud_video (
    input  wire        clk,
    input  wire        tick,
    input  wire [9:0]  h, v,
    input  wire [2:0]  screen,
    input  wire [1:0]  class_p1, class_p2,
    input  wire [3:0]  p_lives,         // {P2, P1}, 2 bits each, 0..3
    input  wire [15:0] p_percent,       // {P2, P1}, 8 bits each, 0..180
    input  wire [1:0]  p_dash_ready, p_skill_ready,
    input  wire [5:0]  weapon_id,       // {P2, P1}
    input  wire [11:0] ammo,            // {P2, P1}, 6 bits each, 0 = unlimited
    output wire        hud_on,          // 1 = this pixel belongs to the HUD
    output wire [11:0] rgb
);
    import penguin_pkg::*;

    localparam logic [11:0] PANEL = 12'h012, WHITE = 12'heff,
        STOCK = 12'h4d6, EMPTY = 12'h234, DASH_IDLE = 12'h467;

    wire [8:0] x = h[9:1], y = v[9:1];
    wire is_p2 = x >= 9'd160;
    // Use the same geometry for both teams. Text still reads left to right.
    wire [8:0] edge_x = is_p2 ? 9'd319 - x : x;
    wire [1:0] class_id = is_p2 ? class_p2 : class_p1;
    wire [1:0] lives = is_p2 ? p_lives[3:2] : p_lives[1:0];
    wire [7:0] percent = is_p2 ? p_percent[15:8] : p_percent[7:0];
    wire [2:0] weapon = is_p2 ? weapon_id[5:3] : weapon_id[2:0];
    wire [5:0] rounds = is_p2 ? ammo[11:6] : ammo[5:0];
    wire dash_ready = is_p2 ? p_dash_ready[1] : p_dash_ready[0];
    wire [11:0] team = is_p2 ? 12'hf75 : 12'h5ef;

    wire enabled = x < 9'd320 && y < 9'd240 &&
                   (screen == SCR_BATTLE || screen == SCR_COUNTDOWN || screen == SCR_PAUSE);

    // Greedily subtract 8, 4, 2 and 1 tens. The residue is the ones digit.
    function automatic [15:0] decimal_pair(input logic [6:0] value);
        logic [6:0] remainder;
        logic [3:0] tens;
        begin
            tens[3] = value >= 7'd80;
            remainder = tens[3] ? value - 7'd80 : value;
            tens[2] = remainder >= 7'd40;
            if (tens[2]) remainder = remainder - 7'd40;
            tens[1] = remainder >= 7'd20;
            if (tens[1]) remainder = remainder - 7'd20;
            tens[0] = remainder >= 7'd10;
            if (tens[0]) remainder = remainder - 7'd10;
            decimal_pair = {4'h3, tens, 4'h3, remainder[3:0]};
        end
    endfunction

    wire hundreds = percent >= 8'd100;
    wire [15:0] percent_pair = decimal_pair(7'(hundreds ? percent - 8'd100 : percent));
    wire [7:0] pct_tens = percent_pair[15:8], pct_ones = percent_pair[7:0];
    wire [11:0] pct_color = percent >= 8'd130 ? 12'hf34 :
                            percent >= 8'd80  ? 12'hf75 :
                            percent >= 8'd40  ? 12'hfd5 : WHITE;

    wire [5:0] capacity;
    weapon_table weapon_stats (
        .weapon_id(weapon), .speed(), .lifetime(), .gap(), .recoil(),
        .knockback(), .lift(), .percent(), .stun(), .pellets(), .capacity(capacity)
    );
    wire [10:0] bar_col = {6'd0, 5'(edge_x - 9'd26)};
    wire bar_filled = capacity == 0 || bar_col * capacity < {rounds, 5'b0};

    logic [87:0] class_name;
    logic [3:0] class_len;
    always_comb begin
        case (class_id)
            CLS_HEAVY:       begin class_name = "HEAVY";       class_len = 4'd5;  end
            CLS_HIGH_JUMPER: begin class_name = "HIGH JUMPER"; class_len = 4'd11; end
            default:         begin class_name = "AGILE";       class_len = 4'd5;  end
        endcase
    end

    wire portrait_pixel = edge_x >= 9'd6 && edge_x < 9'd34 && y >= 9'd6 && y < 9'd34;
    wire gun_pixel = edge_x >= 9'd22 && edge_x < 9'd44 && y >= 9'd210 && y < 9'd222;
    wire [4:0] art_x = gun_pixel ? 5'(edge_x - 9'd22) : 5'(edge_x - 9'd6);
    wire [4:0] art_y = gun_pixel ? 5'(y - 9'd210) : 5'(y - 9'd6);
    wire art_opaque;
    wire [11:0] art_color;
    hud_art art (
        .clk(clk), .is_weapon(gun_pixel), .index(gun_pixel ? weapon : {1'b0, class_id}),
        .is_p2(is_p2), .x(art_x), .y(art_y), .opaque(art_opaque), .color(art_color)
    );

    // Solid geometry uses distance from the nearest screen edge.
    logic panel_on;
    logic [11:0] panel_color;
    always_comb begin
        panel_on = 1'b1;
        panel_color = PANEL;
        if (edge_x >= 9'd4 && edge_x < 9'd36 && y >= 9'd4 && y < 9'd36) begin
            if (edge_x == 9'd4 || edge_x == 9'd35 || y == 9'd4 || y == 9'd35)
                panel_color = team;
        end else if (edge_x >= 9'd39 && edge_x < 9'd55 && y >= 9'd5 && y < 9'd15) begin
            panel_color = team;
        end else if (edge_x >= 9'd40 && edge_x < 9'd95 && y >= 9'd18 && y < 9'd25) begin
            if (edge_x < 9'd57)      panel_color = lives >= 2'd1 ? STOCK : EMPTY;
            else if (edge_x < 9'd59) panel_on = 1'b0;
            else if (edge_x < 9'd76) panel_color = lives >= 2'd2 ? STOCK : EMPTY;
            else if (edge_x < 9'd78) panel_on = 1'b0;
            else                    panel_color = lives == 2'd3 ? STOCK : EMPTY;
        end else if (edge_x >= 9'd4 && edge_x < 9'd62 && y >= 9'd207 && y < 9'd236) begin
            if (edge_x == 9'd4 || edge_x == 9'd61 || y == 9'd207 || y == 9'd235)
                panel_color = team;
            else if (edge_x >= 9'd26 && edge_x < 9'd58 && y >= 9'd227 && y < 9'd232)
                panel_color = bar_filled ? team : EMPTY;
        end else if (edge_x >= 9'd66 && edge_x < 9'd98 && y >= 9'd213 && y < 9'd236) begin
            // As wide as the DASH label above it, clear of the weapon panel.
            if (edge_x == 9'd66 || edge_x == 9'd97 || y == 9'd213 || y == 9'd235)
                panel_color = dash_ready ? team : DASH_IDLE;
            else if (dash_ready)
                panel_color = is_p2 ? 12'h521 : 12'h145;
        end else begin
            panel_on = 1'b0;
        end
    end

    // Select one text run by row and HUD region, then address the single ROM.
    logic [87:0] message;
    logic [3:0] length;
    logic [8:0] text_left, text_top;
    logic [11:0] text_color;
    always_comb begin
        message = '0;
        length = 4'd0;
        text_left = 9'd0;
        text_top = 9'd0;
        text_color = WHITE;
        if (y >= 9'd7 && y < 9'd15) begin
            text_top = 9'd7;
            if (edge_x >= 9'd39 && edge_x < 9'd55) begin
                message = is_p2 ? "P2" : "P1";
                length = 4'd2;
                text_left = is_p2 ? 9'd265 : 9'd39;
                text_color = PANEL;
            end else begin
                message = class_name;
                length = class_len;
                text_left = is_p2 ? 9'd261 - {2'b00, class_len, 3'b000} : 9'd59;
            end
        end else if (y >= 9'd28 && y < 9'd36) begin
            text_top = 9'd28;
            text_color = pct_color;
            length = hundreds ? 4'd7 : pct_tens != "0" ? 4'd6 : 4'd5;
            if (is_p2) begin
                text_left = 9'd280 - {2'b00, length, 3'b000};
                if (hundreds)             message = {"1", pct_tens, pct_ones, "% KB"};
                else if (pct_tens != "0") message = {pct_tens, pct_ones, "% KB"};
                else                      message = {pct_ones, "% KB"};
            end else begin
                text_left = 9'd40;
                if (hundreds)             message = {"KB 1", pct_tens, pct_ones, "%"};
                else if (pct_tens != "0") message = {"KB ", pct_tens, pct_ones, "%"};
                else                      message = {"KB ", pct_ones, "%"};
            end
        end else if (y >= 9'd204 && y < 9'd212) begin
            message = "DASH";
            length = 4'd4;
            text_left = is_p2 ? 9'd222 : 9'd66;
            text_top = 9'd204;
            text_color = team;
        end else if (y >= 9'd221 && y < 9'd229 && edge_x >= 9'd66) begin
            message = is_p2 ? "<" : ">";
            length = 4'd1;
            text_left = is_p2 ? 9'd234 : 9'd78;
            text_top = 9'd221;
            text_color = dash_ready ? team : DASH_IDLE;
        end else if (y >= 9'd226 && y < 9'd234) begin
            message = capacity == 0 ? "#" : decimal_pair({1'b0, rounds});
            length = capacity == 0 ? 4'd1 : 4'd2;
            text_left = is_p2 ? 9'd312 - {2'b00, length, 3'b000} : 9'd8;
            text_top = 9'd226;
            text_color = capacity == 0 ? team : WHITE;
        end
    end

    wire [8:0] text_x = x - text_left;
    wire [2:0] text_row = 3'(y - text_top);
    wire text_on = x >= text_left && text_x < {2'b00, length, 3'b000};
    wire [3:0] char_index = length - 4'd1 - text_x[6:3];
    wire [6:0] ascii = text_on ? message[{char_index, 3'b000} +: 7] : 7'h20;
    wire [7:0] glyph;
    font_rom font (.clk(clk), .ascii(ascii), .row(text_row), .bits(glyph));

    // Address the ROMs on the first edge and register the composite on the second.
    logic enabled_q, panel_on_q, art_on_q, text_on_q, pixel_on;
    logic [2:0] col_q;
    logic [11:0] panel_color_q, text_color_q, pixel_color;
    wire text_pixel = text_on_q && glyph[3'd7 - col_q];
    wire text_shadow = text_on_q && col_q != 0 && glyph[3'd0 - col_q] && text_color_q != PANEL;
    wire art_pixel = art_on_q && art_opaque;

    always_ff @(posedge clk) begin
        enabled_q <= enabled;
        panel_on_q <= panel_on;
        panel_color_q <= panel_color;
        art_on_q <= portrait_pixel || gun_pixel;
        text_on_q <= text_on;
        col_q <= text_x[2:0];
        text_color_q <= text_color;

        pixel_on <= enabled_q && (text_pixel || text_shadow || art_pixel || panel_on_q);
        pixel_color <= text_pixel ? text_color_q : text_shadow ? PANEL :
                       art_pixel ? art_color : panel_on_q ? panel_color_q : 12'h000;
    end
    assign hud_on = pixel_on;
    assign rgb = pixel_color;
endmodule
