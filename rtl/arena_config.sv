// Remembers the chosen map and the two classes.  OWNER: Chaiwat.
// >>> STUB: replace me <<<   See docs/tasks/01-chaiwat.md.
//
// Stub behaviour: always map 0, P1 = Agile, P2 = Heavy.
module arena_config (
    input  wire        clk,
    input  wire        reset,
    input  wire        resolve_map,     // cursors hold the two map votes
    input  wire        resolve_class,   // cursors hold the two classes
    input  wire [1:0]  cursor_p1, cursor_p2,
    output wire [1:0]  map_id,          // penguin_pkg::MAP_*
    output wire [1:0]  class_p1, class_p2    // penguin_pkg::CLS_*
);
    import penguin_pkg::*;

    assign map_id = MAP_SHIPWRECK;
    assign class_p1 = CLS_AGILE;
    assign class_p2 = CLS_HEAVY;
endmodule
