// Camera that follows both penguins and zooms.  OWNER: Akarawit.
// Works already (from the earlier board design); improve if you like.
module arena_camera (
    input  wire        clk,
    input  wire        reset,           // reset or new match
    input  wire        tick,            // one clock per advancing frame
    input  wire [23:0] p_x, p_y,        // {P2, P1}
    output logic signed [11:0] camera_x, camera_y,   // world point at centre
    output logic [8:0] camera_span      // 256 = 1:1, smaller = zoomed in
);
    wire signed [11:0] p1x = $signed(p_x[11:0]),  p1y = $signed(p_y[11:0]);
    wire signed [11:0] p2x = $signed(p_x[23:12]), p2y = $signed(p_y[23:12]);

    // Span is inverse zoom in Q8. The arena coordinates stay in world space.
    logic signed [12:0] dx, dy, mid_x, mid_y, half_w, half_h;
    logic signed [12:0] target_x, target_y, next_span;
    logic signed [17:0] span_x, span_y;

    function automatic signed [12:0] approach(input signed [12:0] value, target);
        logic signed [12:0] delta, step;
        begin
            delta = target - value;
            step = (delta + (delta < 0 ? 13'sd7 : 13'sd0)) >>> 3;
            if (step == 0 && delta != 0) step = delta < 0 ? -13'sd1 : 13'sd1;
            approach = value + step;
        end
    endfunction

    always_comb begin
        dx = $signed(p2x) - $signed(p1x);
        dy = $signed(p2y) - $signed(p1y);
        if (dx < 0) dx = -dx;
        if (dy < 0) dy = -dy;
        span_x = ((dx + 18'sd168) * 18'sd13) >>> 5;
        span_y = ((dy + 18'sd132) * 18'sd9) >>> 4;
        next_span = span_x > span_y ? span_x[12:0] : span_y[12:0];
        if (next_span < 176) next_span = 176;
        if (next_span > 286) next_span = 286;
        next_span = approach($signed({4'b0,camera_span}), next_span);
        half_w = (next_span * 20'sd320) >>> 8;
        half_h = (next_span * 20'sd240) >>> 8;
        mid_x = (($signed(p1x) + $signed(p2x)) >>> 1) + 13'sd16;
        mid_y = (($signed(p1y) + $signed(p2y)) >>> 1);
        target_x = mid_x;
        target_y = mid_y;
        if (target_x < half_w - 48) target_x = half_w - 48;
        if (target_x > 688 - half_w) target_x = 688 - half_w;
        if (target_y < half_h - 112) target_y = half_h - 112;
        if (target_y > 560 - half_h) target_y = 560 - half_h;
    end

    always_ff @(posedge clk) begin
        if (reset) begin
            camera_x <= 320;
            camera_y <= 240;
            camera_span <= 256;
        end else if (tick) begin
            camera_x <= approach($signed(camera_x), target_x);
            camera_y <= approach($signed(camera_y), target_y);
            camera_span <= next_span[8:0];
        end
    end
endmodule
