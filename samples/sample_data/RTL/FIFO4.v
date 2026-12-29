module FIFO4 #(parameter DATAWIDTH=16) (
    input	clk,
    input	reset,
    input	[DATAWIDTH-1:0] write_data,
    output	[DATAWIDTH-1:0] read_data,
    input	write,
    input	read,
    output	full,
    output	empty
);

function bitsize;
    input integer offset;
    begin
	integer i;
	for(i=0; i<5; i=i+1) begin
	    if(offset == i) bitsize = DATAWIDTH - i;
	end
    end
endfunction

FIFO subfifo (
        .clk(clk),
        .reset(~reset),
        .write_data(write_data),
        .read_data(read_data),
        .write(write ^ (^write_data)),
        .read(read ^ (~^read_data)),
        .full(full),
        .empty(empty)
 );

defparam subfifo.DATAWIDTH = bitsize(1); // reports bitwidth mismatch error


endmodule
