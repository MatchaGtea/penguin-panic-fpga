// Numbers for every weapon (pure lookup).  OWNER: Chaiwat.
// Starting values are converted from the browser game (WEAPONS in game.js):
//   speed     : pixels per frame
//   lifetime  : frames
//   gap       : frames between shots
//   recoil    : push on the shooter, 1/16 px per frame
//   knockback : push on the target at 0 %, 1/16 px per frame
//   lift      : upward push, 1/16 px per frame
//   percent   : added to the target's knockback %
//   stun      : frames of reduced control
//   pellets   : bullets per shot (1..3)
//   capacity  : ammo in a crate (0 = unlimited)
// Entry 7 is the Agile snowball (used by the game logic, not a crate weapon).
module weapon_table (
    input  wire [2:0]  weapon_id,
    output logic [5:0] speed,
    output logic [7:0] lifetime,
    output logic [5:0] gap,
    output logic [7:0] recoil,
    output logic [8:0] knockback,
    output logic [7:0] lift,
    output logic [5:0] percent,
    output logic [5:0] stun,
    output logic [2:0] pellets,
    output logic [5:0] capacity
);
    always_comb begin
        // default: 0 Pulse
        speed = 6'd10; lifetime = 8'd147; gap = 6'd13; recoil = 8'd13;
        knockback = 9'd67; lift = 8'd26; percent = 6'd9; stun = 6'd9;
        pellets = 3'd1; capacity = 6'd0;
        case (weapon_id)
            3'd1: begin // Rapid
                speed = 6'd11; gap = 6'd5; recoil = 8'd10; knockback = 9'd49;
                lift = 8'd18; percent = 6'd6; capacity = 6'd22;
            end
            3'd2: begin // Heavy Gun
                speed = 6'd12; gap = 6'd26; recoil = 8'd51; knockback = 9'd147;
                lift = 8'd56; percent = 6'd22; stun = 6'd14; capacity = 6'd7;
            end
            3'd3: begin // Railgun (very fast bullet)
                speed = 6'd36; lifetime = 8'd40; gap = 6'd35; recoil = 8'd64;
                knockback = 9'd176; lift = 8'd61; percent = 6'd28; stun = 6'd16;
                capacity = 6'd6;
            end
            3'd4: begin // Launcher
                speed = 6'd8; lifetime = 8'd177; gap = 6'd38; recoil = 8'd61;
                knockback = 9'd168; lift = 8'd77; percent = 6'd26; stun = 6'd16;
                capacity = 6'd6;
            end
            3'd5: begin // Machine Gun
                speed = 6'd12; gap = 6'd4; recoil = 8'd15; knockback = 9'd54;
                lift = 8'd19; percent = 6'd7; stun = 6'd10; capacity = 6'd34;
            end
            3'd6: begin // Shotgun
                speed = 6'd10; lifetime = 8'd24; gap = 6'd29; recoil = 8'd75;
                knockback = 9'd80; lift = 8'd28; percent = 6'd12; stun = 6'd13;
                pellets = 3'd3; capacity = 6'd7;
            end
            3'd7: begin // Snowball
                speed = 6'd9; lifetime = 8'd120; gap = 6'd0; recoil = 8'd0;
                knockback = 9'd61; lift = 8'd25; percent = 6'd10; stun = 6'd11;
            end
            default: ;
        endcase
    end
endmodule
