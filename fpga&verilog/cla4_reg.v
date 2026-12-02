module cla4_reg(input clk,
                input  [3:0] a, b, input cin,
                output reg [3:0] sum, output reg cout);

    reg [3:0] a_q, b_q;
    reg       cin_q;
    wire [3:0] sum_w;
    wire       cout_w;

    always @(posedge clk) begin
        a_q   <= a;
        b_q   <= b;
        cin_q <= cin;
    end

    cla4 adder(a_q, b_q, cin_q, sum_w, cout_w);

    always @(posedge clk) begin
        sum  <= sum_w;
        cout <= cout_w;
    end
endmodule
