// Generated from the pixel art assets. Scene uses one synchronous ROM read.
module arena_arctic_scene (
    input wire clk,
    input wire [16:0] address,
    output reg [11:0] color
);
    (* rom_style = "block" *) reg [5:0] scene [0:76799];
    reg [5:0] index;
    initial $readmemh("arctic_scene.mem", scene);
    always @(posedge clk) index <= scene[address];
    always @* begin
        case (index)
            6'd0: color = 12'hfff;
            6'd1: color = 12'hdef;
            6'd2: color = 12'hbdf;
            6'd3: color = 12'h9ce;
            6'd4: color = 12'h6fc;
            6'd5: color = 12'h4db;
            6'd6: color = 12'h3bb;
            6'd7: color = 12'h2ba;
            6'd8: color = 12'h57c;
            6'd9: color = 12'h46c;
            6'd10: color = 12'h46c;
            6'd11: color = 12'h46b;
            6'd12: color = 12'h188;
            6'd13: color = 12'h177;
            6'd14: color = 12'h167;
            6'd15: color = 12'h166;
            6'd16: color = 12'h359;
            6'd17: color = 12'h248;
            6'd18: color = 12'h248;
            6'd19: color = 12'h248;
            6'd20: color = 12'h149;
            6'd21: color = 12'h147;
            6'd22: color = 12'h137;
            6'd23: color = 12'h136;
            6'd24: color = 12'h025;
            6'd25: color = 12'h014;
            6'd26: color = 12'h014;
            6'd27: color = 12'h014;
            6'd28: color = 12'h014;
            6'd29: color = 12'h025;
            6'd30: color = 12'h014;
            6'd31: color = 12'h014;
            6'd32: color = 12'h014;
            6'd33: color = 12'h014;
            6'd34: color = 12'h014;
            6'd35: color = 12'h013;
            6'd36: color = 12'h013;
            6'd37: color = 12'h013;
            6'd38: color = 12'h013;
            6'd39: color = 12'h013;
            6'd40: color = 12'h013;
            6'd41: color = 12'h013;
            6'd42: color = 12'h102;
            6'd43: color = 12'h014;
            6'd44: color = 12'h014;
            6'd45: color = 12'h014;
            6'd46: color = 12'h013;
            6'd47: color = 12'h013;
            6'd48: color = 12'h013;
            6'd49: color = 12'h013;
            6'd50: color = 12'h013;
            6'd51: color = 12'h014;
            6'd52: color = 12'h014;
            6'd53: color = 12'h014;
            6'd54: color = 12'h014;
            6'd55: color = 12'h014;
            6'd56: color = 12'h014;
            6'd57: color = 12'h014;
            6'd58: color = 12'h014;
            6'd59: color = 12'h014;
            6'd60: color = 12'h014;
            6'd61: color = 12'h014;
            6'd62: color = 12'h014;
            6'd63: color = 12'h013;
            default: color = 12'h015;
        endcase
    end
endmodule

module arena_penguin (
    input wire cool, input wire [5:0] x, y,
    output wire opaque,
    output reg [11:0] color
);
    reg [127:0] row;
    wire [3:0] index = row[((6'd31-x)*4) +: 4];
    assign opaque = x < 32 && y < 40 && index != 0;
    always @* begin
        case (y)
            0: row = 128'h00000079079000000000000000000000;
            1: row = 128'h000007cc711aa0000000000000000000;
            2: row = 128'h00007bcc1c111a000000000000000000;
            3: row = 128'h0000abcccc1cca800000000000000000;
            4: row = 128'h0007bbbccccccca00000000000000000;
            5: row = 128'h0007bbbbbcccaa1aaaa0000000000000;
            6: row = 128'h000abbbbbbaa31311117900000000000;
            7: row = 128'h000abbbbaa33444444aaaaa000000000;
            8: row = 128'h0000abba44444aaaa931132990000000;
            9: row = 128'h00000aa444a7a4331133333148000000;
            10: row = 128'h00007944aaa333433333343349600000;
            11: row = 128'h00009447444433433343343343900000;
            12: row = 128'h00009993444433433344444443390000;
            13: row = 128'h00007464444433444446688684490000;
            14: row = 128'h00096444444444486869777776870000;
            15: row = 128'h00074444444499777776666777900000;
            16: row = 128'h00094444447972136666662166700000;
            17: row = 128'h00944444467322222266622226900000;
            18: row = 128'h00744449777779779977777997999000;
            19: row = 128'h00944777977741131199973113199000;
            20: row = 128'h00744777772941343371193133390000;
            21: row = 128'h00097977761731433393394234390000;
            22: row = 128'h00009777761994443953137444890000;
            23: row = 128'h00009777661177997553335999990000;
            24: row = 128'h00007766661111112955557112690000;
            25: row = 128'h00099666666111111279792112867000;
            26: row = 128'h00976666766111111111111119666900;
            27: row = 128'h00996666966111111111111116666900;
            28: row = 128'h07766669762211111111111112996790;
            29: row = 128'h09766669762211111111111112876670;
            30: row = 128'h09966697662111111111111112897670;
            31: row = 128'h09776777662211111111111113877770;
            32: row = 128'h00797777766221111111111122979900;
            33: row = 128'h00007977796222111111111222790000;
            34: row = 128'h00009777776622221111122239700000;
            35: row = 128'h00009777797982222222223979700000;
            36: row = 128'h00000997755333722222277313900000;
            37: row = 128'h00000097553333557977533333570000;
            38: row = 128'h00000007555555590007555555590000;
            39: row = 128'h00000000777977900000779777900000;
            default: row = 0;
        endcase
        case (index)
            4'd0: color = 12'h000;
            4'd1: color = 12'hfff;
            4'd2: color = 12'heee;
            4'd3: color = 12'haab;
            4'd4: color = 12'h568;
            4'd5: color = 12'h723;
            4'd6: color = 12'h323;
            4'd7: color = 12'h302;
            4'd8: color = 12'h213;
            4'd9: color = 12'h202;
            4'd10: color = cool ? 12'h045 : 12'h613;
            4'd11: color = cool ? 12'h189 : 12'hb34;
            4'd12: color = cool ? 12'h4ed : 12'hf65;
            default: color = 0;
        endcase
    end
endmodule

module arena_ice_crate (
    input wire [5:0] x, y,
    output wire opaque,
    output reg [11:0] color
);
    reg [79:0] row;
    wire [3:0] index = row[((6'd19-x)*4) +: 4];
    assign opaque = x < 20 && y < 20 && index != 0;
    always @* begin
        case (y)
            0: row = 80'h0dcccdbbbbbbbbdcccc0;
            1: row = 80'hc6111cbccbbbccb1116c;
            2: row = 80'hc111193333333391111d;
            3: row = 80'hd179194444444491791c;
            4: row = 80'hc2113aaaaaaaaaa3112d;
            5: row = 80'hd332c7797777777d333d;
            6: row = 80'h0d7797575555557977d0;
            7: row = 80'h0c5495575555555835d0;
            8: row = 80'h0c4495575555555935d0;
            9: row = 80'h0c4495575555555935d0;
            10: row = 80'h0c5495575555555935d0;
            11: row = 80'h0d5395575555555935d0;
            12: row = 80'h0c5495575555555935d0;
            13: row = 80'h0c5595575555555935d0;
            14: row = 80'hcb8687595555557a686c;
            15: row = 80'hc111daaaaaaaaaad111d;
            16: row = 80'hc157184444444481571d;
            17: row = 80'hc177194545555591751d;
            18: row = 80'hc322287777777782223d;
            19: row = 80'h0cdcdcbbbbbbbbbdccc0;
            default: row = 0;
        endcase
        case (index)
            4'd0: color = 12'h000;
            4'd1: color = 12'hdee;
            4'd2: color = 12'h7ac;
            4'd3: color = 12'h27b;
            4'd4: color = 12'h17b;
            4'd5: color = 12'h16a;
            4'd6: color = 12'h156;
            4'd7: color = 12'h048;
            4'd8: color = 12'h125;
            4'd9: color = 12'h026;
            4'd10: color = 12'h114;
            4'd11: color = 12'h112;
            4'd12: color = 12'h202;
            4'd13: color = 12'h102;
            default: color = 0;
        endcase
    end
endmodule
