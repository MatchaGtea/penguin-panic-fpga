// Orca Ambush surprise: bubbles and a fin in the centre gap for 1.05 s, then
// an orca leaps out of the sea across the middle of the arena and knocks any
// penguin it touches (once per leap). Browser game values converted to world
// units (2 x web) and 1/16 pixel per frame:
//   start 250 px either side of the centre at the sea (y 612),
//   vx 99, vy -195, gravity 4 per frame (web 490 x 0.92), back in the sea at y 616.
// The browser tests a 27 px circle; here a box (no multiply or square root).
// Owner: lead.
module orca_event (
    input  wire        clk,
    input  wire        clear,
    input  wire        update,
    input  wire        start,          // match_events: Orca Ambush begins
    input  wire        from_right,     // random side; it leaps the other way
    input  wire [23:0] p_x, p_y,       // {P2, P1} penguin top-left, world px
    input  wire [1:0]  vulnerable,
    output wire        warning,        // fin and bubbles in the centre gap
    output wire        leaping,
    output wire signed [11:0] orca_x, orca_y,   // centre, world px
    output logic       moving_left,
    output logic [1:0] hit,            // held one frame: this penguin was hit
    output logic [1:0] hit_right       // push it to the right
);
    localparam logic signed [15:0] CENTRE_X = 16'sd660 <<< 4;
    localparam logic signed [15:0] START_Y = 16'sd612 <<< 4, SEA_Y = 16'sd616 <<< 4;
    localparam logic signed [15:0] SPEED_X = 16'sd99, JUMP_VY = -16'sd195, GRAVITY = 16'sd4;
    localparam logic [5:0] WARN_FRAMES = 6'd63;

    logic [1:0] phase;                 // 0 idle, 1 warning, 2 leap
    logic [5:0] timer;
    logic signed [15:0] x, y, vy;
    logic [1:0] done;                  // already hit during this leap

    assign warning = phase == 2'd1;
    assign leaping = phase == 2'd2;
    assign orca_x = 12'(x >>> 4);
    assign orca_y = 12'(y >>> 4);

    // Penguin centre against the orca centre (32 x 40 penguin box).
    logic [1:0] touch, right_side;
    always_comb begin
        for (int i = 0; i < 2; i++) begin : penguin
            logic signed [11:0] dx, dy;
            dx = $signed(p_x[i*12 +: 12]) + 12'sd16 - orca_x;
            dy = $signed(p_y[i*12 +: 12]) + 12'sd20 - orca_y;
            touch[i] = leaping && vulnerable[i] && !done[i] &&
                       dx > -12'sd48 && dx < 12'sd48 && dy > -12'sd40 && dy < 12'sd40;
            right_side[i] = dx > 12'sd4 || (dx >= -12'sd4 && !moving_left);
        end
    end

    always_ff @(posedge clk) begin
        if (clear) begin
            phase <= 2'd0;
            timer <= '0;
            x <= CENTRE_X;
            y <= START_Y;
            vy <= '0;
            done <= '0;
            hit <= '0;
            hit_right <= '0;
            moving_left <= 1'b0;
        end else if (update) begin
            hit <= touch;
            hit_right <= right_side;
            done <= done | touch;
            case (phase)
                2'd0: if (start) begin
                    phase <= 2'd1;
                    timer <= WARN_FRAMES;
                    moving_left <= from_right;
                end
                2'd1: if (timer != 0) timer <= timer - 6'd1;
                      else begin
                          phase <= 2'd2;
                          x <= moving_left ? CENTRE_X + (16'sd250 <<< 4) : CENTRE_X - (16'sd250 <<< 4);
                          y <= START_Y;
                          vy <= JUMP_VY;
                          done <= '0;
                      end
                default: begin
                    x <= moving_left ? x - SPEED_X : x + SPEED_X;
                    y <= y + vy;
                    vy <= vy + GRAVITY;
                    if (vy > 0 && y > SEA_Y) phase <= 2'd0;
                end
            endcase
        end
    end
endmodule
