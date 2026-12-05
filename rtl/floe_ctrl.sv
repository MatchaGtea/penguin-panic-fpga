// The pushable ice floe of Stone Floe. Owner: lead.
// A belly slide into one side sends it to the other end of its track.
module floe_ctrl (
    input  wire        clk,
    input  wire        clear,
    input  wire        update,
    input  wire        has_floe,
    input  wire signed [11:0] start_x, min_x, max_x, floe_y, floe_w,
    input  wire [23:0] p_x, p_y,
    input  wire [1:0]  face,
    input  wire [1:0]  can_push,
    output logic signed [11:0] floe_x,
    output logic signed [11:0] floe_x_next,
    output logic [1:0] pushed
);
    localparam logic signed [11:0] SPEED = 12'sd3;    // pixels per frame

    logic moving_right, moving_left;
    logic stop;
    always_comb begin
        floe_x_next = floe_x;
        stop = 1'b0;
        if (moving_right) begin
            floe_x_next = floe_x + SPEED;
            if (floe_x_next >= max_x) begin floe_x_next = max_x; stop = 1'b1; end
        end else if (moving_left) begin
            floe_x_next = floe_x - SPEED;
            if (floe_x_next <= min_x) begin floe_x_next = min_x; stop = 1'b1; end
        end

        for (int i = 0; i < 2; i++) begin : side
            logic signed [11:0] centre, feet;
            centre = $signed(p_x[i*12 +: 12]) + 12'sd16;
            feet = $signed(p_y[i*12 +: 12]) + 12'sd40;
            pushed[i] = has_floe && can_push[i] &&
                        feet >= floe_y - 12'sd6 && feet <= floe_y + 12'sd44 &&
                        (face[i] ? (centre < floe_x && centre + 12'sd28 >= floe_x)
                                 : (centre > floe_x + floe_w &&
                                    centre - 12'sd28 <= floe_x + floe_w));
        end
    end

    // Opposite pushes in the same frame cancel out.
    wire push_right = (pushed[0] && face[0]) || (pushed[1] && face[1]);
    wire push_left  = (pushed[0] && !face[0]) || (pushed[1] && !face[1]);

    always_ff @(posedge clk) begin
        if (clear) begin
            floe_x <= start_x;
            moving_right <= 1'b0;
            moving_left <= 1'b0;
        end else if (update) begin
            floe_x <= floe_x_next;
            if (pushed != 2'b00) begin
                moving_right <= push_right && !push_left;
                moving_left <= push_left && !push_right;
            end else if (stop) begin
                moving_right <= 1'b0;
                moving_left <= 1'b0;
            end
        end
    end
endmodule
