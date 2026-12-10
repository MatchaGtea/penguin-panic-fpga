// Handles firing, ammunition, randomized weapon crates, and pickups.
module weapon_system (
    input wire clk, input wire reset, input wire tick, input wire running,
    input wire crate_rush,              // sudden death: the next crate comes twice as fast
    input wire golden_crate,            // Golden Fish surprise: one gold crate now
    input wire [23:0] p_x, p_y,
    input wire [1:0] can_pickup, respawn, want_fire,
    input wire [5:0] free_slots,
    input wire [9:0] crate_spawn_x, crate_floor_y,
    output logic [2:0] crate_slot,
    output wire [1:0] fire,
    output wire [5:0] weapon_id,
    output wire [11:0] ammo,
    output logic crate_visible, crate_falling,
    output logic [9:0] crate_x, crate_y,
    output logic [2:0] crate_type,
    output logic crate_golden,          // the crate on screen is gold
    output wire [1:0] overcharge        // 8 s after a gold crate: fire 2 x faster, hits push harder
);
    import penguin_pkg::*;
    logic [2:0] weapon_p1, weapon_p2;
    logic [5:0] ammo_p1, ammo_p2, cooldown1, cooldown2;
    // Seeded once at power-up and never reset, so every match gets a different
    // crate sequence (a reset on new_match made the first crate identical each time).
    logic [15:0] random_state = 16'h1ACE;
    logic [9:0] crate_timer, crate_delay, ground_timer, crate_floor;
    logic spawn_pending;
    logic [8:0] charge1, charge2;       // Golden Fish overcharge frames left
    assign overcharge = {charge2 != 0, charge1 != 0};
    localparam logic [8:0] CHARGE_FRAMES = 9'd480;

    wire [5:0] gap1, gap2, cap1, cap2;
    wire [2:0] pellet1, pellet2;
    wire [5:0] gap1_eff = (gap1 == 0) ? 6'd1 : gap1;
    wire [5:0] gap2_eff = (gap2 == 0) ? 6'd1 : gap2;
    // Overcharged: half the gap between shots (browser 1.8 x rate of fire).
    wire [5:0] gap1_now = charge1 != 0 && gap1_eff > 6'd1 ? gap1_eff >> 1 : gap1_eff;
    wire [5:0] gap2_now = charge2 != 0 && gap2_eff > 6'd1 ? gap2_eff >> 1 : gap2_eff;
    wire [5:0] crate_capacity;

    assign weapon_id = {weapon_p2, weapon_p1};
    assign ammo = {ammo_p2, ammo_p1};
    weapon_table table_p1 (.weapon_id(weapon_p1), .speed(), .lifetime(), .gap(gap1),
        .recoil(), .knockback(), .lift(), .percent(), .stun(), .pellets(pellet1), .capacity(cap1));
    weapon_table table_p2 (.weapon_id(weapon_p2), .speed(), .lifetime(), .gap(gap2),
        .recoil(), .knockback(), .lift(), .percent(), .stun(), .pellets(pellet2), .capacity(cap2));
    weapon_table crate_table (.weapon_id(crate_type), .speed(), .lifetime(), .gap(),
        .recoil(), .knockback(), .lift(), .percent(), .stun(), .pellets(), .capacity(crate_capacity));

    // Firing is combinational so the game can allocate a projectile this frame.
    assign fire[0] = running && !reset && !respawn[0] && want_fire[0] && (cooldown1 == 0) &&
                     (free_slots[2:0] >= {3'b000, pellet1});
    assign fire[1] = running && !reset && !respawn[1] && want_fire[1] && (cooldown2 == 0) &&
                     (free_slots[5:3] >= {3'b000, pellet2});

    function automatic [15:0] lfsr_next(input [15:0] value);
        begin
            lfsr_next = {value[14:0], value[15] ^ value[13] ^ value[12] ^ value[10]};
            if (lfsr_next == 0) lfsr_next = 16'h1ACE;
        end
    endfunction
    // Scale an 8-bit random value to 0..5 with a constant multiply (value*6/256).
    // Each result has 42 or 43 of the 256 inputs, so the choice is almost uniform,
    // unlike folding the unused 6 and 7 back onto 0 and 1.
    function automatic [2:0] pick_of_six(input [7:0] value);
        logic [10:0] scaled;
        begin
            scaled = value * 3'd6;
            pick_of_six = scaled[10:8];
        end
    endfunction
    function automatic [2:0] weapon_from_random(input [7:0] value,
                                                 input [2:0] held1, input [2:0] held2);
        logic [2:0] candidate;
        begin
            case (pick_of_six(value))
                0: candidate=W_RAPID; 1: candidate=W_HEAVY; 2: candidate=W_RAIL;
                3: candidate=W_LAUNCHER; 4: candidate=W_MACHINE; default: candidate=W_SHOTGUN;
            endcase
            if ((candidate == held1) || (candidate == held2))
                candidate = (candidate == W_SHOTGUN) ? W_RAPID : candidate + 1'b1;
            if ((candidate == held1) || (candidate == held2))
                candidate = (candidate == W_SHOTGUN) ? W_RAPID : candidate + 1'b1;
            weapon_from_random=candidate;
        end
    endfunction

    // Free-running: it advances on every clock, so the value sampled when a crate
    // spawns depends on how long the players spent in menus and matches.
    always_ff @(posedge clk) random_state <= lfsr_next(random_state);

    wire [11:0] px1=p_x[11:0], py1=p_y[11:0], px2=p_x[23:12], py2=p_y[23:12];
    wire hit_p1 = can_pickup[0] && (px1 < {2'b0,crate_x}+12'd32) &&
        (px1+12'd32 > {2'b0,crate_x}) && (py1 < {2'b0,crate_y}+12'd30) &&
        (py1+12'd40 > {2'b0,crate_y});
    wire hit_p2 = can_pickup[1] && (px2 < {2'b0,crate_x}+12'd32) &&
        (px2+12'd32 > {2'b0,crate_x}) && (py2 < {2'b0,crate_y}+12'd30) &&
        (py2+12'd40 > {2'b0,crate_y});

    always_ff @(posedge clk) begin
        if (reset) begin
            weapon_p1<=W_PULSE; weapon_p2<=W_PULSE; ammo_p1<=0; ammo_p2<=0;
            cooldown1<=0; cooldown2<=0;
            crate_timer<=0; crate_delay<=10'd227; ground_timer<=0; crate_floor<=0;
            spawn_pending<=0; crate_slot<=0; crate_visible<=0; crate_falling<=0;
            crate_x<=0; crate_y<=0; crate_type<=W_RAPID;
            crate_golden<=0; charge1<=0; charge2<=0;
        end else begin
            if (respawn[0]) begin weapon_p1<=W_PULSE; ammo_p1<=0; cooldown1<=0; charge1<=0; end
            if (respawn[1]) begin weapon_p2<=W_PULSE; ammo_p2<=0; cooldown2<=0; charge2<=0; end
            if (tick && running) begin
                if (charge1 != 0 && !respawn[0]) charge1 <= charge1 - 9'd1;
                if (charge2 != 0 && !respawn[1]) charge2 <= charge2 - 9'd1;
                if (!respawn[0]) begin
                    if (fire[0]) begin
                        cooldown1<=gap1_now-1'b1;
                        if (ammo_p1!=0) begin
                            if (ammo_p1==1) begin weapon_p1<=W_PULSE; ammo_p1<=0; end
                            else ammo_p1<=ammo_p1-1'b1;
                        end
                    end else if (cooldown1!=0) cooldown1<=cooldown1-1'b1;
                end
                if (!respawn[1]) begin
                    if (fire[1]) begin
                        cooldown2<=gap2_now-1'b1;
                        if (ammo_p2!=0) begin
                            if (ammo_p2==1) begin weapon_p2<=W_PULSE; ammo_p2<=0; end
                            else ammo_p2<=ammo_p2-1'b1;
                        end
                    end else if (cooldown2!=0) cooldown2<=cooldown2-1'b1;
                end
                if (!crate_visible) begin
                    if (spawn_pending) begin
                        crate_x<=crate_spawn_x; crate_floor<=crate_floor_y; crate_y<=10'd20;
                        crate_visible<=1; crate_falling<=1; spawn_pending<=0; ground_timer<=0;
                    end else if (golden_crate || crate_timer+{9'd0,crate_rush}+1'b1>=crate_delay) begin
                        // Golden Fish: a crate drops at once (the current one turns gold).
                        if (golden_crate) crate_golden<=1;
                        crate_slot<=pick_of_six(random_state[7:0]);
                        crate_type<=weapon_from_random(random_state[15:8],weapon_p1,weapon_p2);
                        spawn_pending<=1; crate_timer<=0;
                    end else crate_timer<=crate_timer+{9'd0,crate_rush}+1'b1;
                end else if (hit_p1 || hit_p2 || (!crate_falling && ground_timer>=419)) begin
                    // A player can collect a crate while it is still falling.
                    if (hit_p1) begin
                        weapon_p1<=crate_type; ammo_p1<=crate_capacity;
                        if (crate_golden) charge1<=CHARGE_FRAMES;
                    end else if (hit_p2) begin
                        weapon_p2<=crate_type; ammo_p2<=crate_capacity;
                        if (crate_golden) charge2<=CHARGE_FRAMES;
                    end
                    crate_golden<=0;
                    crate_visible<=0; crate_falling<=0; ground_timer<=0; crate_timer<=0;
                    crate_delay<=10'd329+{3'b000,random_state[6:0]};
                end else if (golden_crate) begin
                    crate_golden<=1;
                end else if (crate_falling) begin
                    if (crate_y+10'd2>=crate_floor) begin
                        crate_y<=crate_floor; crate_falling<=0; ground_timer<=0;
                    end else crate_y<=crate_y+10'd2;
                end else ground_timer<=ground_timer+1'b1;
            end
        end
    end
endmodule
