// Sound effects on the Nexys A7 mono audio jack (AUD_PWM / AUD_SD).  Owner: lead.
// One voice: a square wave (or noise) whose half period is set per effect and
// can sweep once per frame. A new effect replaces the playing one unless the
// playing one has a higher priority. Volume is a fixed PWM duty on a ~98 kHz
// carrier, which the board's audio filter removes.
// AUD_PWM is open drain on the board: 0 pulls low, 1 releases (high-Z).
module sound_fx (
    input  wire        clk,
    input  wire        reset,
    input  wire        tick,
    input  wire        mute,           // SW1 up
    input  wire [2:0]  screen,
    input  wire [1:0]  countdown,
    input  wire [11:0] keys_pressed,
    input  wire [1:0]  fire,
    input  wire [3:0]  match_events,   // {alert, ring-out, heavy hit, hit}, one-clock pulses
    output wire        aud_pwm_release,
    output wire        aud_sd
);
    import penguin_pkg::*;

    // Half periods in 25.2 MHz clocks (12.6 MHz / f).
    localparam logic [15:0] HP_A4 = 16'd28636, HP_A5 = 16'd14318, HP_E5 = 16'd19091,
                            HP_B5 = 16'd12727, HP_C5 = 16'd24092;
    localparam logic [7:0]  VOLUME = 8'd48;            // duty out of 256

    // Priorities: bigger wins.
    localparam logic [2:0] P_MENU = 3'd1, P_SHOT = 3'd2, P_HIT = 3'd3, P_COUNT = 3'd4,
                           P_HEAVY = 3'd5, P_RING_OUT = 3'd6, P_ALERT = 3'd7;

    assign aud_sd = !mute;

    // Events that arrive between frames are kept until the next tick.
    logic [3:0] pending;
    logic [2:0] last_screen;
    logic [1:0] last_count;

    wire in_menu = screen == SCR_TITLE || screen == SCR_HOW_TO || screen == SCR_MAP_VOTE || screen == SCR_CHAR_SELECT ||
                   screen == SCR_PAUSE || screen == SCR_RESULT;
    wire moved = (keys_pressed[K_LEFT] | keys_pressed[K_RIGHT] | keys_pressed[K_UP] |
                  keys_pressed[K_DOWN] | keys_pressed[6+K_LEFT] | keys_pressed[6+K_RIGHT] |
                  keys_pressed[6+K_UP] | keys_pressed[6+K_DOWN]);
    wire chose = keys_pressed[K_SHOOT] | keys_pressed[6+K_SHOOT] |
                 keys_pressed[K_DASH] | keys_pressed[6+K_DASH];
    wire count_beep = screen == SCR_COUNTDOWN &&
                      (last_screen != SCR_COUNTDOWN || countdown != last_count);
    wire to_result = screen == SCR_RESULT && last_screen != SCR_RESULT;
    wire pause_flip = (screen == SCR_PAUSE) != (last_screen == SCR_PAUSE);

    // Pick this frame's new effect, if any.
    logic        start;
    logic [2:0]  start_prio;
    logic [15:0] start_period;
    logic signed [11:0] start_sweep;
    logic [5:0]  start_frames;
    logic        start_noise, start_chime;
    always_comb begin
        start = 1'b1;
        start_prio = P_MENU;
        start_period = 16'd10500;
        start_sweep = '0;
        start_frames = 6'd2;
        start_noise = 1'b0;
        start_chime = 1'b0;
        if (pending[3]) begin                       // sudden death / surprise
            start_prio = P_ALERT; start_period = HP_E5; start_frames = 6'd36; start_chime = 1'b1;
        end else if (pending[2]) begin              // ring-out: long falling whistle
            start_prio = P_RING_OUT; start_period = 16'd14000; start_sweep = 12'sd1500;
            start_frames = 6'd24;
        end else if (to_result) begin               // rising fanfare
            start_prio = P_RING_OUT; start_period = HP_C5; start_sweep = -12'sd500;
            start_frames = 6'd30;
        end else if (pending[1]) begin              // heavy hit: low crunch
            start_prio = P_HEAVY; start_period = 16'd3000; start_sweep = 12'sd200;
            start_frames = 6'd10; start_noise = 1'b1;
        end else if (count_beep) begin              // 3, 2, 1 low; GO high
            start_prio = P_COUNT; start_period = countdown == 0 ? HP_A5 : HP_A4;
            start_frames = countdown == 0 ? 6'd18 : 6'd8;
        end else if (pending[0]) begin              // light hit
            start_prio = P_HIT; start_period = 16'd1500; start_frames = 6'd5; start_noise = 1'b1;
        end else if (fire != 0) begin               // shot: short falling blip
            start_prio = P_SHOT; start_period = 16'd9000; start_sweep = 12'sd600;
            start_frames = 6'd4;
        end else if (pause_flip || (in_menu && chose)) begin
            start_prio = P_MENU; start_period = 16'd7875; start_sweep = -12'sd300;
            start_frames = 6'd4;
        end else if (in_menu && moved) begin
            start_prio = P_MENU;
        end else begin
            start = 1'b0;
        end
    end

    // Voice state.
    logic [5:0]  frames_left;
    logic [2:0]  prio;
    logic [15:0] period, base_period, phase;
    logic signed [11:0] sweep;
    logic        noise, chime, square;
    logic [15:0] noise_state = 16'hACE1;
    logic [7:0]  carrier = 8'd0;

    always_ff @(posedge clk) begin
        carrier <= carrier + 8'd1;
        pending <= pending | match_events;
        if (reset) begin
            frames_left <= '0;
            prio <= '0;
            pending <= '0;
            last_screen <= SCR_TITLE;
            last_count <= '0;
            phase <= '0;
            period <= HP_A4;
            square <= 1'b0;
        end else begin
            // Tone generator, every clock.
            if (phase + 16'd1 >= period) begin
                phase <= '0;
                square <= !square;
                noise_state <= {noise_state[14:0],
                                noise_state[15] ^ noise_state[13] ^ noise_state[12] ^ noise_state[10]};
            end else begin
                phase <= phase + 16'd1;
            end

            if (tick) begin
                pending <= match_events;
                last_screen <= screen;
                last_count <= countdown;
                if (start && (frames_left == 0 || start_prio >= prio)) begin
                    prio <= start_prio;
                    frames_left <= start_frames;
                    period <= start_period;
                    base_period <= start_period;
                    sweep <= start_sweep;
                    noise <= start_noise;
                    chime <= start_chime;
                end else if (frames_left != 0) begin
                    frames_left <= frames_left - 6'd1;
                    // Chime: alternate a fifth (E5 / B5) every 8 frames.
                    if (chime)
                        period <= frames_left[2:0] == 3'd0 ?
                                  (period == base_period ? HP_B5 : base_period) : period;
                    else
                        period <= 16'($signed({1'b0, period}) + 17'(sweep));
                end
            end
        end
    end

    wire playing = frames_left != 0 && !mute;
    wire level = noise ? noise_state[0] : square;
    assign aud_pwm_release = playing && level && carrier < VOLUME;
endmodule
