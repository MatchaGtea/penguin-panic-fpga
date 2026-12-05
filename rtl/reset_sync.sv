// Safe reset for the pixel-clock domain. Owner: lead.
//   reset       : high until the clock generator is locked (back to Title).
//   clear_match : SW0, synchronised. Clears the match, back to the map vote.
module reset_sync (
    input  wire  clk,
    input  wire  locked,
    input  wire  sw0,
    output wire  reset,
    output wire  clear_match
);
    // Asynchronous assert, synchronous release.
    (* ASYNC_REG = "TRUE" *) logic [2:0] lock_chain = 3'b000;
    always_ff @(posedge clk or negedge locked)
        if (!locked) lock_chain <= 3'b000;
        else         lock_chain <= {lock_chain[1:0], 1'b1};
    assign reset = !lock_chain[2];

    (* ASYNC_REG = "TRUE" *) logic [1:0] switch_chain = 2'b00;
    always_ff @(posedge clk) switch_chain <= {switch_chain[0], sw0};
    assign clear_match = switch_chain[1];
endmodule
