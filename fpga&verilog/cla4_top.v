`timescale 1ns/1ps
// Part I FPGA top: registered 4-bit CLA (Fig. 1(i)) on the Boolean Board.
//
//  sw[15]    : 0 = MANUAL (a=sw[3:0], b=sw[7:4], cin=sw[8])
//              1 = AUTO   (built-in 8-vector test sequence, repeats)
//  sw[14:13] : test-clock rate  00 ~1.5 Hz | 01 ~1.5 kHz | 10 ~1.56 MHz | 11 100 MHz
//  btn[0]    : synchronous reset
//  led[3:0]  = registered sum     led[4]    = registered cout
//  led[7:5]  = vector index       led[8]    = test-clock toggle
//  led[12:9] = registered a       led[14:13]= rate   led[15] = AUTO
//  Oscilloscope header (Pmod A / Pmod B), pin numbers in boolean_board.xdc:
//    pmoda[0]=tog (flips every test-clock edge: trigger on it)  pmoda[1]=cin_q
//    pmoda[5:2]=sum_q[3:0]   pmoda[6]=cout_q   pmoda[7]=a_q[0]
//    pmodb[3:0]=a_q[3:0]     pmodb[7:4]=b_q[3:0]
module cla4_top #(parameter DIV_SLOW = 26, DIV_MID = 16, DIV_FAST = 6)(
    input         clk,
    input  [15:0] sw,
    input  [3:0]  btn,
    output [15:0] led,
    output [7:0]  pmoda,
    output [7:0]  pmodb
);
    wire       rst  = btn[0];
    wire       auto = sw[15];
    wire [1:0] spd  = sw[14:13];

    // ---------- test-clock enable (one clock domain, no derived clocks) ----------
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

    // ---------- AUTO test vectors {a, b, cin} ----------
    reg [2:0] idx = 0;
    reg [8:0] vec;
    always @* begin
        case (idx)
            3'd0: vec = {4'h5, 4'h3, 1'b0};   // 5+3+0  = 08
            3'd1: vec = {4'hF, 4'h0, 1'b0};   // F+0+0  = 0F
            3'd2: vec = {4'hF, 4'h0, 1'b1};   // F+0+1  = 10  (worst case: cin 0->1)
            3'd3: vec = {4'h6, 4'h7, 1'b0};   // 6+7+0  = 0D
            3'd4: vec = {4'hF, 4'hF, 1'b1};   // F+F+1  = 1F
            3'd5: vec = {4'h3, 4'hA, 1'b1};   // 3+A+1  = 0E
            3'd6: vec = {4'h6, 4'h9, 1'b1};   // 6+9+1  = 10  (SPICE worst case)
            default: vec = {4'h0, 4'h0, 1'b0};// 0+0+0  = 00
        endcase
    end
    always @(posedge clk)
        if (rst)             idx <= 3'd0;
        else if (ce && auto) idx <= idx + 1'b1;

    wire [3:0] a   = auto ? vec[8:5] : sw[3:0];
    wire [3:0] b   = auto ? vec[4:1] : sw[7:4];
    wire       cin = auto ? vec[0]   : sw[8];

    // ---------- input FFs -> CLA -> output FFs ----------
    reg [3:0] a_q = 0, b_q = 0;
    reg       cin_q = 0;
    reg [3:0] sum_q = 0;
    reg       cout_q = 0;
    reg       tog = 0;
    wire [3:0] sum_w;
    wire       cout_w;

    cla4 u_cla (.a(a_q), .b(b_q), .cin(cin_q), .sum(sum_w), .cout(cout_w));

    always @(posedge clk) begin
        if (rst) begin
            a_q <= 0; b_q <= 0; cin_q <= 0; sum_q <= 0; cout_q <= 0; tog <= 0;
        end else if (ce) begin
            a_q <= a;  b_q <= b;  cin_q <= cin;
            sum_q <= sum_w;  cout_q <= cout_w;
            tog <= ~tog;
        end
    end

    assign led   = {auto, spd, a_q, tog, idx, cout_q, sum_q};
    assign pmoda = {a_q[0], cout_q, sum_q, cin_q, tog};
    assign pmodb = {b_q, a_q};
endmodule
