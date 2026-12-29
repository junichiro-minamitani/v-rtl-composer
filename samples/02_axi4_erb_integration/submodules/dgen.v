// Copyright (c) 2017-2026 Junichiro Minamitani
// Supported by Verification Technology Inc.

module dgen 
#(
    parameter DATAWIDTH=32
)
(
    input                       clk,
    input                       n_reset,
    input                       wr,
    input  [DATAWIDTH-1:0]      data_in,
    input                       rd,
    output reg [DATAWIDTH-1:0]  data_out
);

function [DATAWIDTH-1:0] next_value;
    input [DATAWIDTH-1:0] d;
    begin
        next_value = ((d << 29)^(~d << 23)^(d << 17)^(~d << 11)^(d << 5)^(~d>>7));
    end
endfunction


always @(posedge clk) begin
    if(!n_reset) begin
        data_out <= {DATAWIDTH/4{4'b1011}};
    end
    else if(wr) begin
        data_out <= next_value(data_in);
    end
    else if(rd) begin
        data_out <= next_value(data_out);
    end
end

endmodule
