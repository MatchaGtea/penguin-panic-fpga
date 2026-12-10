// Cracking Ice surprise: one drop-through platform shakes for 1.6 s, breaks
// (no collision) for 4.5 s, then comes back, as in the browser game.
// Everything changes on game updates only; outputs are registers.  Owner: lead.
module crack_ice (
    input  wire        clk,
    input  wire        clear,
    input  wire        update,
    input  wire        start,          // match_events: Cracking Ice begins
    input  wire [3:0]  random,
    input  wire [11:0] plat_valid, plat_drop,
    output logic [11:0] broken,        // platforms that cannot be stood on now
    output logic [3:0] index,          // the platform that cracks
    output logic [1:0] state           // 0 solid, 1 cracking, 2 broken
);
    localparam logic [8:0] CRACK_FRAMES = 9'd96, BROKEN_FRAMES = 9'd270;

    logic [8:0] timer;

    // Prefer platforms that can be dropped through (the browser picks those);
    // a map without any falls back to every platform.
    wire [11:0] drop_ok = plat_valid & plat_drop;
    wire [11:0] candidates = drop_ok != 0 ? drop_ok : plat_valid;
    wire [3:0] first = random >= 4'd12 ? random - 4'd12 : random;

    // The first candidate at or after a random place, wrapping round.
    logic [3:0] pick;
    always_comb begin : pick_platform
        logic [4:0] at;
        pick = first;
        for (int k = 11; k >= 0; k--) begin
            at = {1'b0, first} + 5'(k);
            if (at >= 5'd12) at = at - 5'd12;
            if (candidates[at[3:0]]) pick = at[3:0];
        end
    end

    always_ff @(posedge clk) begin
        if (clear) begin
            broken <= '0;
            index <= '0;
            state <= 2'd0;
            timer <= '0;
        end else if (update) begin
            if (state == 2'd0) begin
                if (start && candidates != 0) begin
                    index <= pick;
                    state <= 2'd1;
                    timer <= CRACK_FRAMES;
                end
            end else if (timer != 0) begin
                timer <= timer - 9'd1;
            end else if (state == 2'd1) begin
                broken <= 12'b1 << index;
                state <= 2'd2;
                timer <= BROKEN_FRAMES;
            end else begin
                broken <= '0;
                state <= 2'd0;
            end
        end
    end
endmodule
