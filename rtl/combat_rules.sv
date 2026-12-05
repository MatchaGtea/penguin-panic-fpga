// Collects every hit on each player (bullets, belly slide, slam, gale flap)
// and holds it for one frame; player_physics applies it on the next update.
// Owner: lead. Registering here keeps the logic path short.
module combat_rules (
    input  wire        clk,
    input  wire        clear,
    input  wire        update,
    input  wire [23:0] p_x, p_y,
    input  wire [1:0]  face,
    input  wire [1:0]  vulnerable,
    input  wire [1:0]  ring_out,
    input  wire [1:0]  slide_live, slam_now, flap_now,
    input  wire [23:0] bullet_kb,
    input  wire [15:0] bullet_lift, bullet_pct,
    input  wire [11:0] bullet_stun,
    input  wire [1:0]  bullet_chill,
    output logic [1:0] slide_connected,   // per attacker
    // per target {P2, P1}
    output logic [23:0] imp_kb,
    output logic [15:0] imp_lift, imp_pct,
    output logic [11:0] imp_stun,
    output logic [1:0]  imp_chill
);
    logic signed [11:0] kb [0:1];
    logic [7:0] lift [0:1], pct [0:1];
    logic [5:0] stun [0:1];

    always_comb begin
        for (int t = 0; t < 2; t++) begin : target
            logic a;                      // attacker
            logic signed [11:0] dx, dy, adx, ady;
            logic slide_hit, slam_hit, flap_hit;
            a = (t == 0);
            dx = $signed(p_x[t*12 +: 12]) - $signed(p_x[a*12 +: 12]);
            dy = $signed(p_y[t*12 +: 12]) - $signed(p_y[a*12 +: 12]);
            adx = dx < 0 ? -dx : dx;
            ady = dy < 0 ? -dy : dy;
            slide_hit = slide_live[a] && vulnerable[t] && adx < 12'sd32 && ady < 12'sd30;
            slam_hit  = slam_now[a] && vulnerable[t] && adx <= 12'sd132 && ady <= 12'sd60;
            flap_hit  = flap_now[a] && vulnerable[t] && adx <= 12'sd96 && ady <= 12'sd96;
            slide_connected[a] = slide_hit;

            kb[t] = $signed(bullet_kb[t*12 +: 12]);
            lift[t] = bullet_lift[t*8 +: 8];
            pct[t] = bullet_pct[t*8 +: 8];
            stun[t] = bullet_stun[t*6 +: 6];
            if (slide_hit) begin
                kb[t] = kb[t] + (face[a] ? 12'sd128 : -12'sd128);
                pct[t] = pct[t] + 8'd14;
                if (lift[t] < 8'd64) lift[t] = 8'd64;
                if (stun[t] < 6'd16) stun[t] = 6'd16;
            end
            if (slam_hit) begin
                kb[t] = kb[t] + ((dx > 12'sd2 || (adx <= 12'sd2 && face[a])) ? 12'sd139 : -12'sd139);
                pct[t] = pct[t] + 8'd18;
                if (lift[t] < 8'd69) lift[t] = 8'd69;
                if (stun[t] < 6'd17) stun[t] = 6'd17;
            end
            if (flap_hit) begin
                kb[t] = kb[t] + (dx >= 0 ? 12'sd72 : -12'sd72);
                pct[t] = pct[t] + 8'd6;
                if (lift[t] < 8'd31) lift[t] = 8'd31;
                if (stun[t] < 6'd10) stun[t] = 6'd10;
            end
        end
    end

    always_ff @(posedge clk) begin
        for (int t = 0; t < 2; t++) begin
            if (clear || (update && ring_out[t])) begin
                imp_kb[t*12 +: 12] <= '0;
                imp_lift[t*8 +: 8] <= '0;
                imp_pct[t*8 +: 8] <= '0;
                imp_stun[t*6 +: 6] <= '0;
                imp_chill[t] <= 1'b0;
            end else if (update) begin
                imp_kb[t*12 +: 12] <= kb[t];
                imp_lift[t*8 +: 8] <= lift[t];
                imp_pct[t*8 +: 8] <= pct[t];
                imp_stun[t*6 +: 6] <= stun[t];
                imp_chill[t] <= bullet_chill[t];
            end
        end
    end
endmodule
