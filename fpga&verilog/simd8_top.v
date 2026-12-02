`timescale 1ns/1ps
// Part II FPGA top: registered SIMD-reconfigurable 8-bit adder on the Boolean Board.
//
//  MANUAL (auto = 0):  a = sw[7:0], b = sw[15:8], cin = btn[1], SIMD_MODE = btn[2] (held = 1)
//                      test clock fixed at ~1.5 kHz
//  AUTO   (auto = 1):  built-in 16-vector sequence (8 in mode 0, then 8 in mode 1), repeats;
//                      test-clock rate from sw[1:0]  00 ~1.5 Hz | 01 ~1.5 kHz | 10 ~1.56 MHz | 11 100 MHz
//  btn[3]    : toggles AUTO / MANUAL     btn[0] : synchronous reset
//  led[7:0]  = registered sum    led[8] = registered cout   led[9] = registered SIMD_MODE
//  led[13:10]= vector index      led[14] = test-clock toggle   led[15] = AUTO
//  Oscilloscope header (Pmod A / Pmod B), pin numbers in boolean_board.xdc:
//    pmoda[7:0]=sum_q[7:0]
//    pmodb[0]=tog (flips every test-clock edge: trigger on it)  pmodb[1]=cin_q
//    pmodb[2]=mode_q (SIMD_MODE)  pmodb[3]=cout_q  pmodb[4]=a_q[0]  pmodb[5]=a_q[3]
//    pmodb[6]=a_q[4]  pmodb[7]=a_q[7]
module simd8_top #(parameter DIV_SLOW = 26, DIV_MID = 16, DIV_FAST = 6, DB_W = 20)(
    input         clk,
    input  [15:0] sw,
    input  [3:0]  btn,
    output [15:0] led,
    output [7:0]  pmoda,
    output [7:0]  pmodb
);
    wire rst = btn[0];

    // ---------- debounced toggle of AUTO ----------
    reg [DB_W-1:0] dbc = 0;
    reg b3_s = 0, b3_d = 0, auto = 0;
    always @(posedge clk) begin
        dbc <= dbc + 1'b1;
        if (&dbc) begin
            b3_s <= btn[3];
            b3_d <= b3_s;
            if (b3_s & ~b3_d) auto <= ~auto;
        end
    end

    wire [1:0] spd = auto ? sw[1:0] : 2'b01;

    reg [26:0] pre = 0;
    always @(posedge clk) pre <= rst ? 27'd0 : pre + 1'b1;

    reg ce;
    always @* begin
        case (spd)
            2'b00:   ce = &pre[DIV_SLOW-1:0];
            2'b01:   ce = &pre[DIV_MID-1:0];
            2'b10:   ce = &pre[DIV_FAST-1:0];
            default: ce = 1'b1;
        endcase
    end

    // ---------- AUTO vectors {a[7:0], b[7:0], cin, mode} ----------
    reg [3:0]  idx = 0;
    reg [17:0] vec;
    always @* begin
        case (idx)
            // SIMD_MODE = 0 : one 8-bit adder
            4'd0:  vec = {8'h00, 8'h00, 1'b0, 1'b0};  // 000
            4'd1:  vec = {8'hFF, 8'h00, 1'b0, 1'b0};  // 0FF
            4'd2:  vec = {8'hFF, 8'h00, 1'b1, 1'b0};  // 100  (worst-case carry chain)
            4'd3:  vec = {8'h0F, 8'h01, 1'b0, 1'b0};  // 010  (carry crosses nibble)
            4'd4:  vec = {8'h7F, 8'h01, 1'b0, 1'b0};  // 080
            4'd5:  vec = {8'h55, 8'hAA, 1'b1, 1'b0};  // 100
            4'd6:  vec = {8'hFF, 8'hFF, 1'b1, 1'b0};  // 1FF
            4'd7:  vec = {8'h3C, 8'hC3, 1'b0, 1'b0};  // 0FF
            // SIMD_MODE = 1 : two independent 4-bit adders
            4'd8:  vec = {8'h0F, 8'h01, 1'b0, 1'b1};  // lo F+1=0 (blocked), hi 0   -> 000
            4'd9:  vec = {8'hFF, 8'h00, 1'b0, 1'b1};  // 0FF
            4'd10: vec = {8'hFF, 8'h00, 1'b1, 1'b1};  // lo F+0+1=0 (blocked), hi F -> 0F0
            4'd11: vec = {8'h5A, 8'hA5, 1'b0, 1'b1};  // 0FF
            4'd12: vec = {8'h5A, 8'hA5, 1'b1, 1'b1};  // lo A+5+1=0 (blocked), hi F -> 0F0
            4'd13: vec = {8'hFF, 8'hFF, 1'b1, 1'b1};  // lo F, hi F+F=E c=1         -> 1EF
            4'd14: vec = {8'h88, 8'h88, 1'b0, 1'b1};  // lo 0 (blocked), hi 0 c=1   -> 100
            default: vec = {8'h00, 8'h00, 1'b0, 1'b1};// 000
        endcase
    end
    always @(posedge clk)
        if (rst)             idx <= 4'd0;
        else if (ce && auto) idx <= idx + 1'b1;

    wire [7:0] a    = auto ? vec[17:10] : sw[7:0];
    wire [7:0] b    = auto ? vec[9:2]   : sw[15:8];
    wire       cin  = auto ? vec[1]     : btn[1];
    wire       mode = auto ? vec[0]     : btn[2];

    // ---------- input FFs -> SIMD adder -> output FFs ----------
    reg [7:0] a_q = 0, b_q = 0, sum_q = 0;
    reg       cin_q = 0, mode_q = 0, cout_q = 0, tog = 0;
    wire [7:0] sum_w;
    wire       cout_w;

    simd8 u_simd (.a(a_q), .b(b_q), .cin(cin_q), .simd_mode(mode_q),
                  .sum(sum_w), .cout(cout_w));

    always @(posedge clk) begin
        if (rst) begin
            a_q <= 0; b_q <= 0; cin_q <= 0; mode_q <= 0;
            sum_q <= 0; cout_q <= 0; tog <= 0;
        end else if (ce) begin
            a_q <= a;  b_q <= b;  cin_q <= cin;  mode_q <= mode;
            sum_q <= sum_w;  cout_q <= cout_w;
            tog <= ~tog;
        end
    end

    assign led   = {auto, tog, idx, mode_q, cout_q, sum_q};
    assign pmoda = sum_q;
    assign pmodb = {a_q[7], a_q[4], a_q[3], a_q[0], cout_q, mode_q, cin_q, tog};
endmodule
