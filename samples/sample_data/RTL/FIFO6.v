// Verilog 2001 style
module FIFO #(parameter DATAWIDTH=16) (
    input	    clk,
    input	    reset,
    input	    [DATAWIDTH-1:0] write_data,
    output	logic [DATAWIDTH-1:0] read_data,
    input	    write,
    input	    read,
    output	logic    full,
    output	logic    empty,
    output	[31:0] test_out,
    input 	[31:0] test_in
);

// Old style
/*
module FIFO ( clk, reset, write_data, read_data, write, read, full, empty);
parameter DATAWIDTH=16;
input	    clk;
input	    reset;
input	    [DATAWIDTH-1:0] write_data;
output	    [DATAWIDTH-1:0] read_data;
input	    write;
input	    read;
output	    full;
output	    empty;

reg [DATAWIDTH-1:0] read_data;
wire [DATAWIDTH-1:0] write_data;
wire write;
wire read;
wire full;
wire empty;
*/

///////////////////////////////
logic [DATAWIDTH-1:0] databuf[3:0];
logic [3:0] wrptr;
logic [3:0] rdptr;

function [2:0] truncate(input [3:0] sum);
    truncate = sum[2:0];
endfunction

assign empty = (wrptr == rdptr);
assign full = (wrptr[1:0] == rdptr[1:0]) && (wrptr[2] != rdptr[2]);

always @(posedge clk or negedge reset)
begin
    if(reset == 1'b0) begin
	wrptr[2:0] <= 3'h0;
	rdptr[2:0] <= 3'h0;
	read_data <= {DATAWIDTH{1'b0}};
    end
    else begin
	if(write) begin
	    wrptr[2:0] <= truncate(wrptr + 3'b0001);
	    databuf[wrptr[1:0]] <= write_data;
	end
	if(read) begin
	    rdptr[2:0] <= truncate(rdptr + 3'b0001);
	    read_data <= databuf[rdptr[1:0]];
	end
    end
end

assign rdptr[3] = 1'b0;

always @(posedge clk or negedge reset)
begin
    wrptr[3:2] <= 1'b0;
end


// dummy connection
assign test_out = ~test_in;

endmodule
