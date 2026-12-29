module FIFO3 (
    clk,
    reset,
    write_data,
    read_data,
    write,
    read,
    full,
    empty
);

parameter DATAWIDTH=16;

localparam UNIT_LENGTH = 8;
localparam WIDTH_IN_UNIT = DATAWIDTH/UNIT_LENGTH;

input	clk;
input	reset;
input	[DATAWIDTH-1:0]   write_data;
output	[DATAWIDTH-1:0]   read_data;
input	[WIDTH_IN_UNIT-1:0] write;
input	[WIDTH_IN_UNIT-1:0] read;
output	[WIDTH_IN_UNIT-1:0] full;
output	[WIDTH_IN_UNIT-1:0] empty;


function lsb(input integer i);
    begin
	lsb = i * UNIT_LENGTH;
    end
endfunction

function msb(input integer i);
    begin
	msb = (i+1) * UNIT_LENGTH -1;
    end
endfunction

genvar i;

generate
    wire	[DATAWIDTH-1:0]     first_data, second_data, third_input_data;
    wire	[WIDTH_IN_UNIT-1:0] first_empty, second_full, second_empty, 
				    third_full;

    for(i=0; i<WIDTH_IN_UNIT; i=i+1) begin: FIFO_UNIT

	FIFO #(.DATAWIDTH(UNIT_LENGTH)) subfifo_first (
		.clk(clk),
		.reset(~reset),
		.write_data(write_data[msb(i):lsb(i)]),
		.read_data(first_data[msb(i):lsb(i)]),
		.write(write[i]),
		.read(~second_full[i]),
		.full(full[i]),
		.empty(first_empty[i])
	 );

	FIFO #(.DATAWIDTH(UNIT_LENGTH)) subfifo_second (
		.clk(clk),
		.reset(~reset),
		.write_data(read_data[msb(i):lsb(i)] ^ first_data[msb(i):lsb(i)]),
		.read_data(second_data[msb(i):lsb(i)]),
		.write(~first_empty[i]),
		.read(~third_full[i]),
		.full(second_full[i]),
		.empty(second_empty[i])
	 );

	assign third_input_data[msb(i):lsb(i)] = ~second_data[msb(i):lsb(i)];

	FIFO #(.DATAWIDTH(UNIT_LENGTH)) subfifo_third (
		.clk(clk),
		.reset(~reset),
		.write_data(third_input_data[msb(i):lsb(i)]),
		.read_data(read_data[msb(i):lsb(i)]),
		.write(~second_empty[i]),
		.read(read[i]),
		.full(third_full[i]),
		.empty(empty[i])
	 );

    end
endgenerate

endmodule

