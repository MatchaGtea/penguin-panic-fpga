// Match events and game feel, all decided once per frame from registered
// player state, so nothing here sits on the physics timing path.  Owner: lead.
//   - Sudden death: both players on their last life (KB floor 100 %, crates x2)
//   - Polar surprise (browser game timing): first at 10.5 s, then every 12..16 s,
//     one of five, never the same twice in a row: Orca, Blizzard (7 s wind),
//     Golden Fish crate, Cracking Ice, Low Gravity (8 s). Blizzard and Low
//     Gravity run here; the others get a one-frame start pulse.
//   - Hitstop: the match freezes 3 frames on a heavy hit, 5 on a ring-out
//   - Screen shake: frames left, for arena_top to offset the camera
//   - Banner: which message the menu layer shows over the battle
//   - One-frame pulses for the sound effects
module match_events (
    input  wire        clk,
    input  wire        clear,          // new match / reset
    input  wire        tick,
    input  wire        live,           // battle screen and match not over
    input  wire [3:0]  p_lives,        // {P2, P1}
    input  wire [15:0] p_percent,      // {P2, P1}
    output logic       freeze,         // hitstop: hold the game for this frame
    output logic       low_gravity,
    output logic [1:0] blizzard,       // {blowing left, blowing}
    output logic [4:0] ev_start,       // one update: bit EV_* starts this frame
    output wire [7:0]  random,         // spare random bits for the surprise blocks
    output wire        sudden,
    output logic [3:0] shake,          // frames of shake left, 0 = still
    output logic [3:0] banner,         // penguin_pkg::BAN_*
    output logic       ev_hit, ev_heavy, ev_ring_out, ev_alert   // sound, one clock
);
    import penguin_pkg::*;

    localparam logic [5:0] HEAVY_PCT = 6'd10;          // a hit this big stops time
    localparam logic [8:0] GRAVITY_FRAMES = 9'd480;    // 8 s
    localparam logic [8:0] BLIZZARD_FRAMES = 9'd420;   // 7 s
    localparam logic [7:0] RING_OUT_FRAMES = 8'd60, ALERT_FRAMES = 8'd150;

    assign sudden = p_lives == 4'b0101;

    logic [3:0]  last_lives;
    logic [15:0] last_percent;
    logic [2:0]  freeze_t;
    logic [7:0]  banner_t;
    logic [8:0]  gravity_t, blizzard_t;
    logic [2:0]  last_event;
    logic [1:0]  spin;                         // +1 per surprise, mixed into the pick
    logic [10:0] event_t, event_at;
    logic [15:0] random_state = 16'hBEEF;      // never reset: each match differs

    always_ff @(posedge clk)
        random_state <= {random_state[14:0],
                         random_state[15] ^ random_state[13] ^ random_state[12] ^ random_state[10]};
    assign random = random_state[15:8];

    // Per-player change since the last frame.
    wire [1:0] lost_life = {p_lives[3:2] < last_lives[3:2], p_lives[1:0] < last_lives[1:0]};
    wire [7:0] gain_p1 = p_percent[7:0] - last_percent[7:0];
    wire [7:0] gain_p2 = p_percent[15:8] - last_percent[15:8];
    wire [1:0] got_hit = {p_percent[15:8] > last_percent[15:8], p_percent[7:0] > last_percent[7:0]};
    wire heavy = (got_hit[0] && gain_p1 >= 8'(HEAVY_PCT)) || (got_hit[1] && gain_p2 >= 8'(HEAVY_PCT));
    wire sudden_start = sudden && last_lives != 4'b0101;
    wire event_now = event_t >= event_at;
    // Next surprise: 1..4 places after the last one in the list of five, so
    // it is never the same twice and the other four are equally likely.
    wire [3:0] step = {1'b0, last_event} + 4'd1 + {2'b00, random_state[11:10] ^ spin};
    wire [2:0] next_event = step >= 4'd5 ? 3'(step - 4'd5) : step[2:0];

    assign freeze = freeze_t != 0;

    always_ff @(posedge clk) begin
        ev_hit <= 1'b0;
        ev_heavy <= 1'b0;
        ev_ring_out <= 1'b0;
        ev_alert <= 1'b0;
        // Held until the next frame the game advances, where the blocks act on it.
        if (tick && live && !freeze) ev_start <= '0;
        if (clear) begin
            ev_start <= '0;
            blizzard <= 2'b00;
            blizzard_t <= '0;
            last_event <= EV_LOW_GRAVITY;       // so the first can be any other
            spin <= 2'd0;
            last_lives <= {2'(LIVES_START), 2'(LIVES_START)};
            last_percent <= '0;
            freeze_t <= '0;
            shake <= '0;
            banner <= BAN_NONE;
            banner_t <= '0;
            low_gravity <= 1'b0;
            gravity_t <= '0;
            event_t <= '0;
            event_at <= 11'd630;                // first surprise after 10.5 s
        end else if (tick && live) begin
            last_lives <= p_lives;
            last_percent <= p_percent;
            freeze_t <= freeze_t != 0 ? freeze_t - 3'd1 : 3'd0;
            shake <= shake != 0 ? shake - 4'd1 : 4'd0;

            if (banner_t != 0) banner_t <= banner_t - 8'd1;
            else banner <= BAN_NONE;

            if (gravity_t != 0) gravity_t <= gravity_t - 9'd1;
            else low_gravity <= 1'b0;

            if (blizzard_t != 0) blizzard_t <= blizzard_t - 9'd1;
            else blizzard <= 2'b00;

            // Hits: a frame of freeze and shake scaled to the blow.
            if (lost_life != 0) begin
                freeze_t <= 3'd5;
                shake <= 4'd12;
                ev_ring_out <= 1'b1;
            end else if (heavy) begin
                freeze_t <= 3'd3;
                shake <= 4'd6;
                ev_heavy <= 1'b1;
            end else if (got_hit != 0) begin
                ev_hit <= 1'b1;
            end

            // Banners: the newest message wins, sudden death over everything.
            if (sudden_start) begin
                banner <= BAN_SUDDEN;
                banner_t <= ALERT_FRAMES;
                ev_alert <= 1'b1;
            end else if (event_now) begin
                case (next_event)
                    EV_ORCA:     banner <= BAN_ORCA;
                    EV_BLIZZARD: banner <= random_state[12] ? BAN_BLIZZARD_L : BAN_BLIZZARD_R;
                    EV_GOLD:     banner <= BAN_GOLD;
                    EV_CRACK:    banner <= BAN_CRACK;
                    default:     banner <= BAN_LOW_GRAVITY;
                endcase
                banner_t <= ALERT_FRAMES;
                ev_alert <= 1'b1;
            end else if (lost_life != 0 && banner != BAN_SUDDEN) begin
                banner <= lost_life[0] ? BAN_RING_OUT_P1 : BAN_RING_OUT_P2;
                banner_t <= RING_OUT_FRAMES;
            end

            // Polar surprise schedule: 12 s plus up to 4.25 s.
            if (event_now) begin
                last_event <= next_event;
                spin <= spin + 2'd1;            // the LFSR is read at fixed frame steps, so its
                                                // bits repeat patterns: this spreads the picks
                ev_start <= 5'b1 << next_event;
                if (next_event == EV_LOW_GRAVITY) begin
                    low_gravity <= 1'b1;
                    gravity_t <= GRAVITY_FRAMES;
                end
                if (next_event == EV_BLIZZARD) begin
                    blizzard <= {random_state[12], 1'b1};
                    blizzard_t <= BLIZZARD_FRAMES;
                end
                event_t <= '0;
                event_at <= 11'd720 + {3'b000, random_state[7:0]};
            end else begin
                event_t <= event_t + 11'd1;
            end
        end
    end
endmodule
