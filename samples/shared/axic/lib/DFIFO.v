// Copyright (c) 2017-2026 Junichiro Minamitani
// Supported by Verification Technology Inc.

module DFIFO
#(
	parameter DATAWIDTH = 32,
	parameter FIFODEPTH = 512
)
(
	input      	clk,
	input       n_reset,
	input       valid_in,
	input       [DATAWIDTH-1:0] data_in,
	output reg  ready_in = 1'b1,
	input       ready_out,
	output      [DATAWIDTH-1:0] data_out,
	output      valid_out
);


localparam RAM_PTR_SIZE = $clog2(FIFODEPTH);
localparam LATENCY = (FIFODEPTH >= 512) ? 2 : 1;
localparam OUTFIFO_DEPTH = 4;
localparam FIFO_PTR_SIZE = $clog2(OUTFIFO_DEPTH);

//////////////////

wire write_req, read_req;
reg  write_req_d = 1'b0;
reg  [DATAWIDTH-1:0] data_in_d = {DATAWIDTH{1'b0}};

//////////////////

reg  ram_full = 1'b0;
reg  ram_empty = 1'b1;
wire ram_will_empty, ram_will_full, write_to_ram, read_from_ram;

reg  [RAM_PTR_SIZE:0] ram_wrptr = {RAM_PTR_SIZE+1{1'b0}};
reg  [RAM_PTR_SIZE:0] ram_rdptr = {RAM_PTR_SIZE+1{1'b0}};
wire [RAM_PTR_SIZE:0] inc_ramwrptr, inc_ramrdptr;

wire  [RAM_PTR_SIZE-1:0] waddr;
wire  [RAM_PTR_SIZE-1:0] raddr;

//////////////////

wire [DATAWIDTH-1:0] rdata;
reg  [DATAWIDTH-1:0] rdata_d = {DATAWIDTH{1'b0}};
reg  [LATENCY-1:0] rdata_valid_latency = {LATENCY{1'b0}};
reg  rdata_valid = 1'b0;
wire  rdata_valid_d;

reg  [DATAWIDTH-1:0] fifo [OUTFIFO_DEPTH-1:0];
reg  [FIFO_PTR_SIZE:0] fifo_wrptr = {FIFO_PTR_SIZE+1{1'b0}};
reg  [FIFO_PTR_SIZE:0] fifo_rdptr = {FIFO_PTR_SIZE+1{1'b0}};
wire [FIFO_PTR_SIZE:0] inc_fifowrptr, inc_fifordptr;

reg  fifo_full = 1'b0;
reg  fifo_empty = 1'b1;
wire fifo_will_empty, fifo_will_full, write_to_fifo;

///////////////////////

assign write_req = ready_in  & valid_in;
assign read_req  = ready_out & valid_out;

///////////////////////
assign inc_ramwrptr = ram_wrptr + 1'b1;
assign inc_ramrdptr = ram_rdptr + 1'b1;

assign ram_will_empty = (ram_wrptr == inc_ramrdptr);
assign ram_will_full =  ((inc_ramwrptr[RAM_PTR_SIZE] != ram_rdptr[RAM_PTR_SIZE]) && (inc_ramwrptr[RAM_PTR_SIZE-1:0] == ram_rdptr[RAM_PTR_SIZE-1:0]));

assign write_to_ram = write_req_d & ~ram_full;
assign read_from_ram = ~ram_empty & (fifo_empty | read_req);

always @(posedge clk) begin
	if(!n_reset) begin
		data_in_d <= {DATAWIDTH{1'b0}};
		write_req_d <= 1'b0;
	end
	else begin
		casex({write_req, write_to_ram})
		2'b1?: begin // write_req
			data_in_d <= data_in;
			write_req_d <= 1'b1;
		end

		2'b01: begin // write_to_ram
			write_req_d <= 1'b0;
		end
		endcase
	end
end


always @(posedge clk) begin
	if(!n_reset) begin
		ram_full <= 1'b0;
		ram_empty <= 1'b1;
		ram_wrptr <= {RAM_PTR_SIZE+1{1'b0}};
		ram_rdptr <= {RAM_PTR_SIZE+1{1'b0}};
		rdata_valid <= 1'b0;
		ready_in <= 1'b1;
	end
	else begin
		casex({write_to_ram, read_from_ram})
		2'b10: begin // write
			ram_full <= ram_will_full;
			ram_empty <= 1'b0;
			ram_wrptr <= inc_ramwrptr;
			rdata_valid <= 1'b0;
			ready_in <= ~ram_will_full;
		end

		2'b01: begin // read & !empty
			ram_full <= 1'b0;
			ram_empty <= ram_will_empty;
			ram_rdptr <= inc_ramrdptr;
			rdata_valid <= 1'b1;
			ready_in <= 1'b1;
		end

		2'b11: begin // write & read & !empty
			ram_wrptr <= inc_ramwrptr;
			ram_rdptr <= inc_ramrdptr;
			rdata_valid <= 1'b1;
		end

		2'b00: begin
			rdata_valid <= 1'b0;
		end
		endcase
	end
end

assign waddr = ram_wrptr[RAM_PTR_SIZE-1:0];
assign raddr = ram_rdptr[RAM_PTR_SIZE-1:0];

DPRAM #(.WIDTH(DATAWIDTH), .WORDS(FIFODEPTH), .LATENCY(LATENCY))
ram
(
	.clk	(clk			),
	.waddr	(waddr			),
	.wdata	(data_in_d		),
	.wen	(write_to_ram	),
	.raddr	(raddr			),
	.rdata	(rdata			)
);

//////////////////////////////////////////

always @(posedge clk) begin
	if(!n_reset) begin
		rdata_valid_latency <= {LATENCY{1'b0}};
		rdata_d <= {DATAWIDTH{1'b0}};
	end
	else begin
		rdata_valid_latency <= (rdata_valid_latency << 1) | rdata_valid;
		rdata_d <= rdata;
	end
end

assign rdata_valid_d = rdata_valid_latency[LATENCY-1];

assign inc_fifowrptr = fifo_wrptr + 1'b1;
assign inc_fifordptr = fifo_rdptr + 1'b1;

assign fifo_will_empty = (fifo_wrptr == inc_fifordptr);
assign fifo_will_full =  ((inc_fifowrptr[FIFO_PTR_SIZE] != fifo_rdptr[FIFO_PTR_SIZE]) && (inc_fifowrptr[FIFO_PTR_SIZE-1:0] == fifo_rdptr[FIFO_PTR_SIZE-1:0]));

assign write_to_fifo = rdata_valid_d & ~fifo_full;

always @(posedge clk) begin
	if(!n_reset) begin
		fifo_full <= 1'b0;
		fifo_empty <= 1'b1;
		fifo_wrptr <= {FIFO_PTR_SIZE+1{1'b0}};
		fifo_rdptr <= {FIFO_PTR_SIZE+1{1'b0}};
	end
	else begin
		casex({write_to_fifo, read_req})
		2'b10: begin // write
			fifo_full <= fifo_will_full;
			fifo_empty <= 1'b0;
			fifo_wrptr <= inc_fifowrptr;
			fifo[fifo_wrptr[FIFO_PTR_SIZE-1:0]] <= rdata_d;
		end

		2'b01: begin // read & !empty
			fifo_full <= 1'b0;
			fifo_empty <= fifo_will_empty;
			fifo_rdptr <= inc_fifordptr;
		end

		2'b11: begin // write & read & !empty
			fifo_wrptr <= inc_fifowrptr;
			fifo_rdptr <= inc_fifordptr;
			fifo[fifo_wrptr[FIFO_PTR_SIZE-1:0]] <= rdata_d;
		end
		endcase
	end
end

assign data_out = fifo[fifo_rdptr[FIFO_PTR_SIZE-1:0]];
assign valid_out = ~fifo_empty;

endmodule

