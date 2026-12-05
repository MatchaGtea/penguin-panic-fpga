// Fire rate, ammo, weapon crates and pickups.  OWNER: Chaiwat.
// >>> STUB: replace me <<<   See docs/tasks/01-chaiwat.md.
//
// Stub behaviour: Pulse only (unlimited), no crates.
module weapon_system (
    input  wire        clk,
    input  wire        reset,           // reset or new match
    input  wire        tick,
    input  wire        running,         // match is advancing
    input  wire [23:0] p_x, p_y,        // {P2, P1} top-left, pixels
    input  wire [1:0]  can_pickup,      // alive and not protected
    input  wire [1:0]  respawn,         // pulse: lost a life, back to Pulse
    input  wire [1:0]  want_fire,       // wants to shoot this frame
    input  wire [5:0]  free_slots,      // {P2, P1} free bullet slots 0..4
    input  wire [9:0]  crate_spawn_x,   // from arena_maps for crate_slot
    input  wire [9:0]  crate_floor_y,
    output wire [2:0]  crate_slot,      // which spawn point to ask for
    output wire [1:0]  fire,            // combinational: a shot leaves now
    output wire [5:0]  weapon_id,       // {P2, P1}
    output wire [11:0] ammo,            // {P2, P1}, 6 bits each
    output wire        crate_visible,
    output wire        crate_falling,
    output wire [9:0]  crate_x, crate_y,
    output wire [2:0]  crate_type
);
    import penguin_pkg::*;

    assign weapon_id = {W_PULSE, W_PULSE};
    assign ammo = 12'd0;
    assign crate_slot = 3'd0;
    assign crate_visible = 1'b0;
    assign crate_falling = 1'b0;
    assign crate_x = 10'd0;
    assign crate_y = 10'd0;
    assign crate_type = W_PULSE;

    localparam logic [2:0] PULSE_ID = penguin_pkg::W_PULSE;
    wire [5:0] gap;
    weapon_table pulse (
        .weapon_id(PULSE_ID), .speed(), .lifetime(), .gap(gap), .recoil(),
        .knockback(), .lift(), .percent(), .stun(), .pellets(), .capacity()
    );

    for (genvar i = 0; i < 2; i++) begin : shooter
        logic [5:0] cooldown;
        assign fire[i] = want_fire[i] && cooldown == 0 && free_slots[i*3 +: 3] != 0;
        always_ff @(posedge clk) begin
            if (reset || respawn[i])   cooldown <= '0;
            else if (tick && running) begin
                if (fire[i])           cooldown <= gap - 6'd1;
                else if (cooldown != 0) cooldown <= cooldown - 6'd1;
            end
        end
    end
endmodule
