// Latches the resolved map and both player classes for the current match.
module arena_config (
    input wire clk, input wire reset,
    input wire resolve_map, input wire resolve_class,
    input wire [1:0] cursor_p1, cursor_p2,
    output logic [1:0] map_id,
    output logic [1:0] class_p1, class_p2
);
    import penguin_pkg::*;
    logic [7:0] entropy_counter;

    // This counter runs continuously so unsynchronised player input selects
    // one of the two map votes from a changing frame-scale counter phase.
    always_ff @(posedge clk) begin
        entropy_counter <= entropy_counter + 1'b1;
        if (reset) begin
            entropy_counter <= 0;
            map_id <= MAP_SHIPWRECK;
            class_p1 <= CLS_AGILE;
            class_p2 <= CLS_HEAVY;
        end else begin
            if (resolve_map) begin
                if (cursor_p1 == cursor_p2) map_id <= cursor_p1;
                else map_id <= entropy_counter[6] ? cursor_p1 : cursor_p2;
            end
            if (resolve_class) begin
                class_p1 <= cursor_p1;
                class_p2 <= cursor_p2;
            end
        end
    end
endmodule
