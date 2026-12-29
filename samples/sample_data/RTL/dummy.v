
module dummy(
   addr, rdata
    );

parameter P_ID = 5'h01;
parameter P_VALUE = {27'h000000, P_ID};
//parameter P_VALUE = {32'h00000001}; 

input [31:0] addr;
output  [31:0] rdata;

always @(*)
begin
    for(i=0; i<4; i=i+1) begin
	rdata = 0;
    end

    case (addr)
    32'h0000: rdata = 3;
    32'h0001: rdata = 4;
    default: rdata = 0;
    endcase
end

endmodule
