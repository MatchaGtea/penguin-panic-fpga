// All bullets and snowballs: spawn, flight, hit detection, deflection.
// Owner: lead. Slots 0..3 are filled by P1, 4..7 by P2.
// A gale flap can hand a bullet to the other player (owner changes).
module projectile_system (
    input  wire        clk,
    input  wire        clear,
    input  wire        update,
    input  wire [23:0] p_x, p_y,          // {P2, P1}, pixels
    input  wire [1:0]  face_next,
    input  wire [1:0]  vulnerable,
    input  wire [1:0]  ring_out,
    input  wire [1:0]  flap_now,
    input  wire [1:0]  fire,              // from weapon_system
    input  wire [1:0]  snowball,          // from player_physics
    input  wire [5:0]  weapon_id,         // {P2, P1}
    input  wire signed [11:0] kill_left, kill_right,
    output logic [5:0] free_slots,        // {P2, P1}, 0..4
    output wire [1:0]  slot_free,
    output wire [95:0] shot_x, shot_y,
    output wire [7:0]  shot_visible, shot_flash, shot_right,
    output wire [23:0] shot_kind,
    // damage done to each player this frame, {P2, P1}
    output logic [23:0] bullet_kb,        // signed 12 bits each
    output logic [15:0] bullet_lift, bullet_pct,
    output logic [11:0] bullet_stun,
    output logic [1:0]  bullet_chill
);
    import penguin_pkg::*;

    logic               active [0:7], right [0:7], owner [0:7];
    logic signed [11:0] bx [0:7];
    logic signed [15:0] by [0:7];         // 4 fractional bits
    logic signed [8:0]  bvy [0:7];
    logic [2:0]         kind [0:7];
    logic [7:0]         ttl [0:7];

    // Stats of the weapon each flying bullet came from.
    wire [5:0] fly_speed [0:7];
    wire [7:0] fly_life [0:7];
    wire [8:0] fly_kb [0:7];
    wire [7:0] fly_lift [0:7];
    wire [5:0] fly_pct [0:7];
    wire [5:0] fly_stun [0:7];
    for (genvar s = 0; s < 8; s++) begin : slot_stats
        weapon_table table_i (
            .weapon_id(kind[s]), .speed(fly_speed[s]), .lifetime(fly_life[s]),
            .gap(), .recoil(), .knockback(fly_kb[s]), .lift(fly_lift[s]),
            .percent(fly_pct[s]), .stun(fly_stun[s]), .pellets(), .capacity()
        );
    end

    // Stats of what each player is about to launch.
    wire [2:0] new_kind [0:1];
    wire [7:0] new_life [0:1];
    wire [2:0] new_pellets [0:1];
    for (genvar i = 0; i < 2; i++) begin : spawn_stats
        assign new_kind[i] = snowball[i] ? W_SNOWBALL : weapon_id[i*3 +: 3];
        weapon_table table_i (
            .weapon_id(new_kind[i]), .speed(), .lifetime(new_life[i]),
            .gap(), .recoil(), .knockback(), .lift(), .percent(), .stun(),
            .pellets(new_pellets[i]), .capacity()
        );
    end

    // ---------------- Flight, deflection, hits ---------------------------
    logic               n_active [0:7], n_right [0:7], n_owner [0:7];
    logic signed [11:0] n_bx [0:7];
    logic signed [15:0] n_by [0:7];
    logic signed [8:0]  n_bvy [0:7];
    logic [2:0]         n_kind [0:7];
    logic [7:0]         n_ttl [0:7];

    // What each slot does to each player this frame, index = player*8 + slot
    // (zero when it does not hit that player).
    logic [11:0] part_kb [0:15];
    logic [7:0]  part_pct [0:15], part_lift [0:15], part_stun [0:15];
    logic [15:0] part_chill;

    function automatic logic [7:0] max2(input logic [7:0] a, input logic [7:0] b);
        max2 = a > b ? a : b;
    endfunction

    always_comb begin
        for (int s = 0; s < 8; s++) begin : flight
            logic t;                      // the player this bullet can hit
            logic deflect, hit;
            logic signed [11:0] tx, ty, step, moved_x, now_y, moved_y, dx, dy;
            logic signed [15:0] moved_y_fp;
            t = !owner[s];
            tx = $signed(p_x[t*12 +: 12]);
            ty = $signed(p_y[t*12 +: 12]);
            step = $signed({6'b0, fly_speed[s]});
            moved_x = right[s] ? bx[s] + step : bx[s] - step;
            moved_y_fp = by[s] + bvy[s];
            now_y = by[s] >>> 4;
            moved_y = moved_y_fp >>> 4;
            dx = bx[s] - (tx + 12'sd16);
            dy = now_y - (ty + 12'sd20);
            deflect = active[s] && flap_now[t] &&
                      dx <= 12'sd64 && dx >= -12'sd64 && dy <= 12'sd64 && dy >= -12'sd64;
            hit = active[s] && !deflect && vulnerable[t] &&
                  ((now_y >= ty && now_y < ty + 12'sd40) ||
                   (moved_y >= ty && moved_y < ty + 12'sd40)) &&
                  (right[s] ? (bx[s] < tx + 12'sd32 && moved_x >= tx)
                            : (bx[s] >= tx && moved_x < tx + 12'sd32));

            n_active[s] = active[s];
            n_right[s] = right[s];
            n_owner[s] = owner[s];
            n_bx[s] = bx[s];
            n_by[s] = by[s];
            n_bvy[s] = bvy[s];
            n_kind[s] = kind[s];
            n_ttl[s] = ttl[s];

            if (active[s]) begin
                if (deflect) begin
                    n_owner[s] = t;       // the flapping player owns it now
                    n_right[s] = !right[s];
                    n_bvy[s] = -bvy[s];
                    n_ttl[s] = fly_life[s];
                end else begin
                    n_bx[s] = moved_x;
                    n_by[s] = moved_y_fp;
                    if (kind[s] == W_SNOWBALL) n_bvy[s] = bvy[s] + 9'sd1;
                    n_ttl[s] = ttl[s] - 8'd1;
                    if (moved_x < kill_left || moved_x > kill_right || ttl[s] <= 8'd1 || hit)
                        n_active[s] = 1'b0;
                end
            end

            for (int i = 0; i < 2; i++) begin
                part_kb[i*8 + s]   = (hit && t == i) ? (right[s] ? {3'b0, fly_kb[s]} : -{3'b0, fly_kb[s]}) : 12'd0;
                part_pct[i*8 + s]  = (hit && t == i) ? {2'b0, fly_pct[s]} : 8'd0;
                part_lift[i*8 + s] = (hit && t == i) ? fly_lift[s] : 8'd0;
                part_stun[i*8 + s] = (hit && t == i) ? {2'b0, fly_stun[s]} : 8'd0;
                part_chill[i*8 + s] = hit && t == i && kind[s] == W_SNOWBALL;
            end
        end

        // Total per player as a tree of 3 levels (a chain of 8 was too slow).
        for (int i = 0; i < 2; i++) begin : total
            bullet_kb[i*12 +: 12] =
                ((part_kb[i*8 + 0] + part_kb[i*8 + 1]) + (part_kb[i*8 + 2] + part_kb[i*8 + 3])) +
                ((part_kb[i*8 + 4] + part_kb[i*8 + 5]) + (part_kb[i*8 + 6] + part_kb[i*8 + 7]));
            bullet_pct[i*8 +: 8] =
                ((part_pct[i*8 + 0] + part_pct[i*8 + 1]) + (part_pct[i*8 + 2] + part_pct[i*8 + 3])) +
                ((part_pct[i*8 + 4] + part_pct[i*8 + 5]) + (part_pct[i*8 + 6] + part_pct[i*8 + 7]));
            bullet_lift[i*8 +: 8] =
                max2(max2(max2(part_lift[i*8 + 0], part_lift[i*8 + 1]), max2(part_lift[i*8 + 2], part_lift[i*8 + 3])),
                     max2(max2(part_lift[i*8 + 4], part_lift[i*8 + 5]), max2(part_lift[i*8 + 6], part_lift[i*8 + 7])));
            bullet_stun[i*6 +: 6] = 6'(
                max2(max2(max2(part_stun[i*8 + 0], part_stun[i*8 + 1]), max2(part_stun[i*8 + 2], part_stun[i*8 + 3])),
                     max2(max2(part_stun[i*8 + 4], part_stun[i*8 + 5]), max2(part_stun[i*8 + 6], part_stun[i*8 + 7]))));
            bullet_chill[i] = part_chill[i*8 +: 8] != 0;
        end

        // ---------------- New bullets --------------------------------------
        for (int i = 0; i < 2; i++) begin : spawn
            logic [2:0] remaining;
            logic signed [11:0] ox, oy;
            remaining = snowball[i] ? 3'd1 : fire[i] ? new_pellets[i] : 3'd0;
            ox = $signed(p_x[i*12 +: 12]) + (face_next[i] ? 12'sd32 : 12'sd0);
            oy = $signed(p_y[i*12 +: 12]) + 12'sd14;
            for (int k = 0; k < SLOTS_PER_PLAYER; k++) begin : slot
                int s;
                s = i * SLOTS_PER_PLAYER + k;
                if (!active[s] && remaining != 0) begin
                    n_active[s] = 1'b1;
                    n_owner[s] = (i == 1);
                    n_right[s] = face_next[i];
                    n_bx[s] = ox;
                    n_by[s] = $signed({oy, 4'b0});
                    n_kind[s] = new_kind[i];
                    n_ttl[s] = new_life[i];
                    // Snowball arcs; shotgun pellets spread up / level / down.
                    n_bvy[s] = snowball[i] ? -9'sd22 :
                               new_pellets[i] != 3'd3 ? 9'sd0 :
                               remaining == 3'd3 ? -9'sd32 :
                               remaining == 3'd2 ? 9'sd0 : 9'sd32;
                    remaining = remaining - 3'd1;
                end
            end
        end
    end

    always_comb begin
        free_slots = '0;
        for (int s = 0; s < 8; s++)
            if (!active[s])
                free_slots[(s/4)*3 +: 3] = free_slots[(s/4)*3 +: 3] + 3'd1;
    end
    assign slot_free = {free_slots[5:3] != 0, free_slots[2:0] != 0};

    always_ff @(posedge clk) begin
        for (int s = 0; s < 8; s++) begin
            if (clear) begin
                active[s] <= 1'b0;
                right[s] <= 1'b0;
                owner[s] <= (s >= 4);
                bx[s] <= '0;
                by[s] <= '0;
                bvy[s] <= '0;
                kind[s] <= '0;
                ttl[s] <= '0;
            end else if (update) begin
                // A ring-out removes that player's bullets.
                active[s] <= n_active[s] && !ring_out[n_owner[s]];
                right[s] <= n_right[s];
                owner[s] <= n_owner[s];
                bx[s] <= n_bx[s];
                by[s] <= n_by[s];
                bvy[s] <= n_bvy[s];
                kind[s] <= n_kind[s];
                ttl[s] <= n_ttl[s];
            end
        end
    end

    for (genvar s = 0; s < 8; s++) begin : shot_ports
        assign shot_x[s*12 +: 12] = bx[s];
        assign shot_y[s*12 +: 12] = 12'(by[s] >>> 4);
        assign shot_kind[s*3 +: 3] = kind[s];
        assign shot_visible[s] = active[s];
        assign shot_right[s] = right[s];
        assign shot_flash[s] = active[s] && ttl[s] == fly_life[s];
    end
endmodule
