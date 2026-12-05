// Lives, knockback %, weapon and ammo drawn on top of the arena.
// OWNER: Pinyapad.  >>> STUB: draws nothing <<<  See docs/tasks/02-pinyapad.md.
//
// Rule: hud_on / rgb must correspond to pixel (h, v) exactly 2 clocks after
// h, v arrive (see menu_video.sv for a working example with text).
module hud_video (
    input  wire        clk,
    input  wire        tick,
    input  wire [9:0]  h, v,
    input  wire [2:0]  screen,
    input  wire [1:0]  class_p1, class_p2,
    input  wire [3:0]  p_lives,         // {P2, P1}, 2 bits each, 0..3
    input  wire [15:0] p_percent,       // {P2, P1}, 8 bits each, 0..180
    input  wire [1:0]  p_dash_ready, p_skill_ready,
    input  wire [5:0]  weapon_id,       // {P2, P1}
    input  wire [11:0] ammo,            // {P2, P1}, 6 bits each, 0 = unlimited
    output wire        hud_on,          // 1 = this pixel belongs to the HUD
    output wire [11:0] rgb
);
    assign hud_on = 1'b0;
    assign rgb = 12'h000;
endmodule
