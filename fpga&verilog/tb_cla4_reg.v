module tb_cla4_reg;
    reg        clk;
    reg  [3:0] a, b;
    reg        cin;
    wire [3:0] sum;
    wire       cout;
    integer i, errors;
    reg [4:0] expected [0:511];

    cla4_reg dut(clk, a, b, cin, sum, cout);

    initial clk = 0;
    always #5 clk = ~clk;

    initial begin
        $dumpfile("cla4_reg.vcd");
        $dumpvars(0, tb_cla4_reg);
        errors = 0;
        a = 0; b = 0; cin = 0;
        for (i = 0; i < 514; i = i + 1) begin
            @(negedge clk);
            if (i < 512) begin
                a = i[8:5]; b = i[4:1]; cin = i[0];
                expected[i] = a + b + cin;
            end
            @(posedge clk); #1;
            if (i >= 1 && i <= 512) begin
                if ({cout, sum} !== expected[i-1]) begin
                    errors = errors + 1;
                    $display("FAIL vector %0d: expected %0d got %0d", i-1, expected[i-1], {cout,sum});
                end
            end
        end
        $display("Done. Errors = %0d (tested 512 cases, one per clock)", errors);
        $finish;
    end
endmodule
