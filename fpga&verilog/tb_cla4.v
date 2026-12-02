module tb_cla4;
    reg  [3:0] a, b;
    reg        cin;
    wire [3:0] sum;
    wire       cout;
    integer i, j, k, errors;

    cla4 dut(a, b, cin, sum, cout);

    initial begin
        $dumpfile("cla4.vcd");
        $dumpvars(0, dut);
        errors = 0;
        for (i = 0; i < 16; i = i + 1)
            for (j = 0; j < 16; j = j + 1)
                for (k = 0; k < 2; k = k + 1) begin
                    a = i; b = j; cin = k;
                    #1;
                    if ({cout, sum} !== a + b + cin) begin
                        errors = errors + 1;
                        $display("FAIL: %d + %d + %d gave %d", a, b, cin, {cout,sum});
                    end
                end
        $display("Done. Errors = %0d (tested 512 cases)", errors);
        $finish;
    end
endmodule
