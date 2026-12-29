module FIFO3 (
    clk,
    reset,
    write_data,
    read_data,
    write,
    read,
    full,
    empty,
    read_sel
);


parameter P_ID = 5'h01;
parameter P_VALUE = {27'h000000, P_ID};

input	clk;
input	reset;
input	[16-1:0] write_data;
output	[16-1:0] read_data;
input	[4-1:0] write;
input	[4-1:0] read;
output	[4-1:0] full;
output	[4-1:0] empty;
input	[4-1:0] read_sel;

function lsb(input integer i);
    begin
	lsb = i * 8;
    end
endfunction

function msb(input integer i);
    begin
	msb = (i+1) * 8 -1;
    end
endfunction

genvar i,j;

generate
    wire	[16-1:0]     data_in[4-1:0], data_out [4-1:0];
    wire	[16-1:0]     swap_data [4-1:0];
    wire	[16-1:0]     tmp_data  [4-1:0];

    for(i=0; i<4; i=i+1) begin: FIFO_BANK

	assign data_in[i] = write_data | P_VALUE;

	FIFO #(.DATAWIDTH(16)) subfifo(
		.clk(clk),
		.reset(~reset),
		.write_data(data_in[i]),
		.read_data(data_out[i]),
		.write(write[i]),
		.read(read[i]),
		.full(full[i]),
		.empty(empty[i])
	 );

	for(j=0; j<16/8; j=j+1) begin: READ_SWAP
	    assign swap_data[i][msb(j):lsb(j)] = data_out[i][msb(16/8-1-j):lsb(16/8-1-j)];
	end

	if(i==0) 
	    assign tmp_data[i] = read_sel[i] ? swap_data[i] : {16{1'b0}};
	else
	    assign tmp_data[i] = read_sel[i] ? swap_data[i] : tmp_data[i-1];
    end

    assign read_data = tmp_data[4-1];

endgenerate

endmodule

