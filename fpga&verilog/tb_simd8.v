module tb_simd8;
    reg  [7:0] a, b;
    reg        cin, simd_mode;
    wire [7:0] sum;
    wire       cout;
    integer i, j, k, errors;
    reg [8:0] exp8;         
    reg [4:0] exp_lo, exp_hi; 

    simd8 dut(a, b, cin, simd_mode, sum, cout);

    initial begin
        $dumpfile("simd8.vcd");
        $dumpvars(0, dut);
        errors = 0;

        simd_mode = 0;
        for (i = 0; i < 256; i = i + 1)
            for (j = 0; j < 256; j = j + 1)
                for (k = 0; k < 2; k = k + 1) begin
                    a = i; b = j; cin = k; #1;
                    exp8 = a + b + cin;
                    if ({cout, sum} !== exp8) begin
                        errors = errors + 1;
                        $display("FAIL mode0: a=%h b=%h cin=%b sum=%h cout=%b",
                                 a, b, cin, sum, cout);
                    end
                end
        $display("Mode 0 done. Errors so far = %0d", errors);

        simd_mode = 1;
        for (i = 0; i < 256; i = i + 1)
            for (j = 0; j < 256; j = j + 1)
                for (k = 0; k < 2; k = k + 1) begin
                    a = i; b = j; cin = k; #1;
                    exp_lo = a[3:0] + b[3:0] + cin;  
                    exp_hi = a[7:4] + b[7:4];        
                    if (sum[3:0] !== exp_lo[3:0] ||
                        sum[7:4] !== exp_hi[3:0] ||
                        cout     !== exp_hi[4]) begin
                        errors = errors + 1;
                        $display("FAIL mode1: a=%h b=%h cin=%b sum=%h cout=%b",
                                 a, b, cin, sum, cout);
                    end
                end
        $display("Mode 1 done. Errors so far = %0d", errors);

        simd_mode = 0; a = 8'hFF; b = 8'h00; cin = 0; #5;
        cin = 1; #5;
        $display("Mode0 FF+00+1: cout=%b sum=%h (expect 1, 00)", cout, sum);

        simd_mode = 1; a = 8'h0F; b = 8'h01; cin = 0; #5;
        $display("Mode1 0F+01: sum=%h (expect 00, carry blocked)", sum);

        $display("Done. Total Errors = %0d", errors);
        $finish;
    end
endmodule
