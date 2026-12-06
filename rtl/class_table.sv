// Movement numbers for each penguin class.  OWNER: Pinyapad.
// See docs/tasks/02-pinyapad.md.  Units: 1/16 pixel per frame.
// (Abilities themselves - snowball, slam, gale flap - are in player_physics.)
module class_table (
    input  wire [1:0]  class_id,          // 0 Agile, 1 Heavy, 2 High Jumper
    output logic [7:0] walk_max,
    output logic [7:0] jump_vel,
    output logic [7:0] air_jump_vel,
    output logic [3:0] gravity,
    output logic [7:0] max_fall,
    output logic [7:0] glide_fall,        // max fall while holding jump
    output logic [5:0] kb_scale,          // 16 = normal, less = heavier
    output logic [7:0] dash_cooldown      // frames
);
    import penguin_pkg::*;

    always_comb begin
        // Agile is also the fallback for the unused class ID.
        gravity = 4'd4;
        max_fall = 8'd141;
        glide_fall = 8'd141;
        case (class_id)
            CLS_HEAVY: begin
                walk_max = 8'd53;
                jump_vel = 8'd100;
                air_jump_vel = 8'd95;
                kb_scale = 6'd12;
                dash_cooldown = 8'd141;
            end
            CLS_HIGH_JUMPER: begin
                walk_max = 8'd59;
                jump_vel = 8'd121;
                air_jump_vel = 8'd119;
                glide_fall = 8'd48;
                kb_scale = 6'd16;
                dash_cooldown = 8'd129;
            end
            default: begin
                walk_max = 8'd65;
                jump_vel = 8'd106;
                air_jump_vel = 8'd101;
                kb_scale = 6'd17;
                dash_cooldown = 8'd81;
            end
        endcase
    end
endmodule
