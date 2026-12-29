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

parameter DATAWIDTH=16;

localparam BANK_SIZE = 4;

input	clk;
input	reset;
input	[DATAWIDTH-1:0] write_data;
output	[DATAWIDTH-1:0] read_data;
input	[BANK_SIZE-1:0] write;
input	[BANK_SIZE-1:0] read;
output	[BANK_SIZE-1:0] full;
output	[BANK_SIZE-1:0] empty;
input	[BANK_SIZE-1:0] read_sel;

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

// read ok
wire [1:0] dummy0;
wire [1:0] dummy1 [7:0];

assign dummy0 = dummy1[0][1:0];

// read NG
/*
wire [1:0] dummy2 [7:0][3:0];
wire [1:0][7:0] dummy3;
wire [1:0][7:0] dummy4 [3:0];
wire [1:0][7:0] dummy5 [3:0][3:0];

assign dummy1[1] = dummy2[3][3];
assign dummy1[2] = dummy3[0][1:0];
*/

genvar i,j;

generate
    wire	[DATAWIDTH-1:0]     data_in[BANK_SIZE-1:0], data_out [BANK_SIZE-1:0];
    wire	[DATAWIDTH-1:0]     swap_data [BANK_SIZE-1:0];
    wire	[DATAWIDTH-1:0]     tmp_data  [BANK_SIZE-1:0];

    for(i=0; i<BANK_SIZE; i=i+1) begin: FIFO_BANK

	assign data_in[i] = write_data;

	FIFO #(.DATAWIDTH(DATAWIDTH)) subfifo(
		.clk(clk),
		.reset(~reset),
		.write_data(data_in[i]),
		.read_data(data_out[i]),
		.write(write[i]),
		.read(read[i]),
		.full(full[i]),
		.empty(empty[i])
	 );

	for(j=0; j<DATAWIDTH/8; j=j+1) begin: READ_SWAP
	    assign swap_data[i][msb(j):lsb(j)] = data_out[i][msb(DATAWIDTH/8-1-j):lsb(DATAWIDTH/8-1-j)];
	end

	if(i==0) 
	    assign tmp_data[i] = read_sel[i] ? swap_data[i] : {DATAWIDTH{1'b0}};
	else
	    assign tmp_data[i] = read_sel[i] ? swap_data[i] : tmp_data[i-1];
    end

    assign read_data = tmp_data[BANK_SIZE-1];

endgenerate

endmodule

