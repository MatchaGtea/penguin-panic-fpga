// Camera that frames both penguins like the browser game (updateCamera in
// game.js).  OWNER: Akarawit.  Works already; improve if you like.
//
// World units are twice the browser's, and the VGA screen is twice the
// browser canvas, so the browser zoom value applies directly:
//     camera_span = 256 / zoom      zoom 1.02 .. 0.54  ->  span 251 .. 474
module arena_camera (
    input  wire        clk,
    input  wire        reset,           // reset or new match
    input  wire        tick,            // one clock per advancing frame
    input  wire [23:0] p_x, p_y,        // {P2, P1} penguin top-left
    output logic signed [11:0] camera_x, camera_y,   // world point at centre
    output logic [8:0] camera_span      // 256 = 1:1, bigger = zoomed out
);
    localparam logic signed [13:0] CENTRE_X = 14'sd660, CENTRE_Y = 14'sd376;
    localparam logic signed [13:0] SPAN_MIN = 14'sd251, SPAN_MAX = 14'sd474;
    localparam logic [8:0] SPAN_START = 9'd388;          // zoom 0.66

    wire signed [13:0] p1x = $signed(p_x[11:0]),  p1y = $signed(p_y[11:0]);
    wire signed [13:0] p2x = $signed(p_x[23:12]), p2y = $signed(p_y[23:12]);

    // ---- stage 1: bounding box of the two penguins ---------------------
    logic signed [13:0] dx, top, bottom, mid_x, mid_y;
    logic falling;
    always_ff @(posedge clk) begin
        dx    <= p1x > p2x ? p1x - p2x : p2x - p1x;
        mid_x <= ((p1x + p2x) >>> 1) + 14'sd16;
        top   <= (p1y < p2y ? p1y : p2y) + 14'sd8;
        falling <= p1y > 14'sd452 || p2y > 14'sd452 ||
                   p1x < 14'sd328 || p2x < 14'sd328 ||
                   p1x > 14'sd960 || p2x > 14'sd960;
        bottom <= (p1y > p2y ? p1y : p2y) + 14'sd40;
    end
    // Someone near the edge or the sea: keep the water in view.
    wire signed [13:0] low = (falling && bottom < 14'sd580) ? 14'sd580 : bottom;

    // ---- stage 2: zoom needed to fit the box ---------------------------
    wire signed [19:0] fit_x = ((dx + 20'sd470) * 20'sd13) >>> 5;          // x 0.4
    wire signed [19:0] fit_y = ((low - top + 20'sd276) * 20'sd17) >>> 5;   // x 0.533
    logic signed [13:0] span_target;
    always_ff @(posedge clk) begin
        mid_y <= ((top + low) >>> 1) - 14'sd12;
        if (fit_x > SPAN_MAX || fit_y > SPAN_MAX)      span_target <= SPAN_MAX;
        else if (fit_x < SPAN_MIN && fit_y < SPAN_MIN) span_target <= SPAN_MIN;
        else span_target <= fit_x > fit_y ? fit_x[13:0] : fit_y[13:0];
    end

    // ---- stage 3: centre, pulled toward the arena and clamped ----------
    wire signed [13:0] span = $signed({5'b0, camera_span});
    wire signed [13:0] half_w = span + (span >>> 2);        // 320 * span / 256
    wire signed [13:0] half_h = span - (span >>> 4);        // 240 * span / 256
    wire signed [13:0] off_x = mid_x - CENTRE_X, off_y = mid_y - CENTRE_Y;

    logic signed [13:0] min_x, max_x, min_y, max_y, want_x, want_y;
    always_comb begin
        min_x = half_w - 14'sd176;
        if (min_x > CENTRE_X) min_x = CENTRE_X;
        max_x = 14'sd1496 - half_w;
        if (max_x < CENTRE_X) max_x = CENTRE_X;
        min_y = half_h - 14'sd24;
        if (min_y < 14'sd212) min_y = 14'sd212;
        if (min_y > CENTRE_Y) min_y = CENTRE_Y;
        max_y = 14'sd728 - half_h;
        if (max_y > 14'sd452) max_y = 14'sd452;
        if (max_y < CENTRE_Y) max_y = CENTRE_Y;

        want_x = CENTRE_X + off_x - (off_x >>> 3) - (off_x >>> 5);   // 0.84
        want_y = CENTRE_Y + off_y - (off_y >>> 2);                   // 0.75
        if (want_x < min_x) want_x = min_x;
        if (want_x > max_x) want_x = max_x;
        if (want_y < min_y) want_y = min_y;
        if (want_y > max_y) want_y = max_y;
    end

    logic signed [13:0] target_x, target_y;
    always_ff @(posedge clk) begin
        target_x <= want_x;
        target_y <= want_y;
    end

    // Move one eighth of the remaining distance each frame (at least 1).
    function automatic signed [13:0] approach(input signed [13:0] value, target);
        logic signed [13:0] delta, step;
        begin
            delta = target - value;
            step = (delta + (delta < 0 ? 14'sd7 : 14'sd0)) >>> 3;
            if (step == 0 && delta != 0) step = delta < 0 ? -14'sd1 : 14'sd1;
            approach = value + step;
        end
    endfunction

    always_ff @(posedge clk) begin
        if (reset) begin
            camera_x <= 12'(CENTRE_X);
            camera_y <= 12'(CENTRE_Y);
            camera_span <= SPAN_START;
        end else if (tick) begin
            camera_x <= 12'(approach(14'(camera_x), target_x));
            camera_y <= 12'(approach(14'(camera_y), target_y));
            camera_span <= 9'(approach(span, span_target));
        end
    end
endmodule
