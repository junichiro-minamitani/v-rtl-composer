module BUFWRAP
#(
    parameter BITWIDTH=16
) (
    input [BITWIDTH-1:0] IN,
    output [BITWIDTH-1:0] OUT
);

genvar i;

generate
    for(i=0; i<BITWIDTH; i=i+1) begin: BUF
	assign OUT[i] = IN[i];
    end
endgenerate

endmodule
