module simd8(input [7:0] a, b, input cin, input simd_mode,
             output [7:0] sum, output cout);

    wire c_mid;      
    wire c_gated;    

    cla4 cla0(a[3:0], b[3:0], cin,     sum[3:0], c_mid);

    assign c_gated = c_mid & ~simd_mode; 

    cla4 cla1(a[7:4], b[7:4], c_gated, sum[7:4], cout);
endmodule
