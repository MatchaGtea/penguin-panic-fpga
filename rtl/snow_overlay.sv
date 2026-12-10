// Falling snow over the arena, drawn from the pixel position and a frame
// counter only (no memory). Two layers at different speeds; one flake can
// sit in each 16 x 16 cell of the 320 x 240 grid.  Owner: lead.
// snow_on / color are valid VIDEO_LATENCY (2) clocks after h, v.
module snow_overlay (
    input  wire        clk,
    input  wire        tick,
    input  wire        enable,         // battle screens, outdoor maps
    input  wire [1:0]  blizzard,       // {to the left, blowing}: snow streams sideways
    input  wire [9:0]  h, v,
    output logic       snow_on,
    output logic [11:0] color
);
    logic [7:0] frame = 8'd0;
    logic [8:0] drift = 9'd0;          // extra sideways shift from the Blizzard
    always_ff @(posedge clk) if (tick) begin
        frame <= frame + 8'd1;
        if (blizzard[0]) drift <= blizzard[1] ? drift + 9'd3 : drift - 9'd3;
    end

    wire [8:0] x = h[9:1], y = v[9:1];

    // Near layer: 0.5 px per frame down, slow drift right. Far layer: 0.25.
    wire [8:0] near_x = x - {4'd0, frame[7:3]} + drift;
    wire [7:0] near_y = y[7:0] - {1'b0, frame[7:1]};
    wire [8:0] far_x  = x + 9'd7 + {drift[8], drift[8:1]};
    wire [7:0] far_y  = y[7:0] - {2'b00, frame[7:2]} + 8'd5;

    // big = 1: a 2 x 2 flake (near layer), else a single pixel.
    function automatic logic flake(input logic [8:0] fx, input logic [7:0] fy, input logic [8:0] salt,
                                   input logic big);
        logic [17:0] mix;
        logic [7:0] hash;
        begin
            mix = {fx[8:4], fy[7:4]} * 9'd173 + salt;
            hash = mix[8:1] ^ {fy[7:4], fx[7:4]};
            // A flake in about one cell in four, at a spot set by the hash.
            flake = hash[1:0] == 2'b10 &&
                    (big ? fx[3:1] == hash[5:3] && fy[3:1] == {hash[7:6], 1'b1}
                         : fx[3:0] == hash[5:2] && fy[3:0] == {hash[7:6], 2'b10});
        end
    endfunction

    wire near_on = flake(near_x, near_y, 9'd0, 1'b1);
    wire far_on  = flake(far_x, far_y, 9'd301, 1'b0);

    logic near_q, far_q;
    always_ff @(posedge clk) begin
        near_q <= enable && near_on;
        far_q <= enable && far_on;
        snow_on <= near_q || far_q;
        color <= near_q ? 12'hfff : 12'hdef;
    end
endmodule
