module FIFO3 #( parameter DATAWIDTH = 16 ) (
                input				clk,
                input				reset,
                input			[DATAWIDTH - 1:0]	write_data,
                output			[DATAWIDTH - 1:0]	read_data,
                input			[DATAWIDTH/8 - 1:0]	write,
                input			[DATAWIDTH/8 - 1:0]	read,
                output			[DATAWIDTH/8 - 1:0]	full,
                output			[DATAWIDTH/8 - 1:0]	empty
    );

    wire		[31:0]	first_data;
    wire		[31:0]	second_data;
    wire		[31:0]	third_input_data;
    wire		[3:0]	first_empty;
    wire		[3:0]	second_full;
    wire		[3:0]	second_empty;
    wire		[3:0]	third_full;

    function lsb ( input integer i);
        begin
            lsb = i * 8;
        end
    endfunction

    function msb ( input integer i);
        begin
            msb = (i + 1) * 8 - 1;
        end
    endfunction


    FIFO #( .DATAWIDTH(8) ) FIFO_UNIT_0_subfifo_first (
        .clk(clk),
        .reset(~reset),
        .write_data(write_data[7:0]),
        .read_data(first_data[7:0]),
        .write(write[0]),
        .read(~second_full[0]),
        .full(full[0]),
        .empty(first_empty[0])
    );

    FIFO #( .DATAWIDTH(8) ) FIFO_UNIT_0_subfifo_second (
        .clk(clk),
        .reset(~reset),
        .write_data(read_data[7:0] ^ first_data[7:0]),
        .read_data(second_data[7:0]),
        .write(~first_empty[0]),
        .read(~third_full[0]),
        .full(second_full[0]),
        .empty(second_empty[0])
    );


    assign third_input_data[7:0] = ~second_data[7:0];

    FIFO #( .DATAWIDTH(8) ) FIFO_UNIT_0_subfifo_third (
        .clk(clk),
        .reset(~reset),
        .write_data(third_input_data[7:0]),
        .read_data(read_data[7:0]),
        .write(~second_empty[0]),
        .read(read[0]),
        .full(third_full[0]),
        .empty(empty[0])
    );

    FIFO #( .DATAWIDTH(8) ) FIFO_UNIT_1_subfifo_first (
        .clk(clk),
        .reset(~reset),
        .write_data(write_data[15:8]),
        .read_data(first_data[15:8]),
        .write(write[1]),
        .read(~second_full[1]),
        .full(full[1]),
        .empty(first_empty[1])
    );

    FIFO #( .DATAWIDTH(8) ) FIFO_UNIT_1_subfifo_second (
        .clk(clk),
        .reset(~reset),
        .write_data(read_data[15:8] ^ first_data[15:8]),
        .read_data(second_data[15:8]),
        .write(~first_empty[1]),
        .read(~third_full[1]),
        .full(second_full[1]),
        .empty(second_empty[1])
    );


    assign third_input_data[15:8] = ~second_data[15:8];

    FIFO #( .DATAWIDTH(8) ) FIFO_UNIT_1_subfifo_third (
        .clk(clk),
        .reset(~reset),
        .write_data(third_input_data[15:8]),
        .read_data(read_data[15:8]),
        .write(~second_empty[1]),
        .read(read[1]),
        .full(third_full[1]),
        .empty(empty[1])
    );

    FIFO #( .DATAWIDTH(8) ) FIFO_UNIT_2_subfifo_first (
        .clk(clk),
        .reset(~reset),
        .write_data(write_data[23:16]),
        .read_data(first_data[23:16]),
        .write(write[2]),
        .read(~second_full[2]),
        .full(full[2]),
        .empty(first_empty[2])
    );

    FIFO #( .DATAWIDTH(8) ) FIFO_UNIT_2_subfifo_second (
        .clk(clk),
        .reset(~reset),
        .write_data(read_data[23:16] ^ first_data[23:16]),
        .read_data(second_data[23:16]),
        .write(~first_empty[2]),
        .read(~third_full[2]),
        .full(second_full[2]),
        .empty(second_empty[2])
    );


    assign third_input_data[23:16] = ~second_data[23:16];

    FIFO #( .DATAWIDTH(8) ) FIFO_UNIT_2_subfifo_third (
        .clk(clk),
        .reset(~reset),
        .write_data(third_input_data[23:16]),
        .read_data(read_data[23:16]),
        .write(~second_empty[2]),
        .read(read[2]),
        .full(third_full[2]),
        .empty(empty[2])
    );

    FIFO #( .DATAWIDTH(8) ) FIFO_UNIT_3_subfifo_first (
        .clk(clk),
        .reset(~reset),
        .write_data(write_data[31:24]),
        .read_data(first_data[31:24]),
        .write(write[3]),
        .read(~second_full[3]),
        .full(full[3]),
        .empty(first_empty[3])
    );

    FIFO #( .DATAWIDTH(8) ) FIFO_UNIT_3_subfifo_second (
        .clk(clk),
        .reset(~reset),
        .write_data(read_data[31:24] ^ first_data[31:24]),
        .read_data(second_data[31:24]),
        .write(~first_empty[3]),
        .read(~third_full[3]),
        .full(second_full[3]),
        .empty(second_empty[3])
    );


    assign third_input_data[31:24] = ~second_data[31:24];

    FIFO #( .DATAWIDTH(8) ) FIFO_UNIT_3_subfifo_third (
        .clk(clk),
        .reset(~reset),
        .write_data(third_input_data[31:24]),
        .read_data(read_data[31:24]),
        .write(~second_empty[3]),
        .read(read[3]),
        .full(third_full[3]),
        .empty(empty[3])
    );

endmodule
