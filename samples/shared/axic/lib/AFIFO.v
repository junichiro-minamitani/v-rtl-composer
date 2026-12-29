// Copyright (c) 2017-2026 Junichiro Minamitani
// Supported by Verification Technology Inc.

module AFIFO
#(
    parameter DATAWIDTH = 32,
    parameter FIFODEPTH = 8
)
(
    input       clk,
    input       n_reset,
    input       valid_in,
    input       [DATAWIDTH-1:0] data_in,
    output reg  ready_in = 1'b1,
    input       ready_out,
    output      [DATAWIDTH-1:0] data_out,
    output      valid_out,
    output reg  full
);


localparam PTR_SIZE = $clog2(FIFODEPTH);

wire write_req, read_req;
reg  write_req_d;

reg  empty;
wire will_empty, will_full, write_to_fifo;

reg  [DATAWIDTH-1:0] data_in_d;
reg  [DATAWIDTH-1:0] fifo [FIFODEPTH-1:0];

reg  [PTR_SIZE:0] wrptr;
reg  [PTR_SIZE:0] rdptr;
wire [PTR_SIZE:0] inc_wrptr, inc_rdptr;

assign write_req = ready_in  & valid_in;
assign read_req  = ready_out & valid_out;

assign inc_wrptr = wrptr + 1'b1;
assign inc_rdptr = rdptr + 1'b1;

assign will_empty = (wrptr == inc_rdptr);
assign will_full =  ((inc_wrptr[PTR_SIZE] != rdptr[PTR_SIZE]) && (inc_wrptr[PTR_SIZE-1:0] == rdptr[PTR_SIZE-1:0]));

assign write_to_fifo = write_req_d & ~full;

always @(posedge clk) begin
    if(!n_reset) begin
        data_in_d <= {DATAWIDTH{1'b0}};
        write_req_d <= 1'b0;
    end
    else begin
        casex({write_req, write_to_fifo})
        2'b1?: begin // write_req
            data_in_d <= data_in;
            write_req_d <= 1'b1;
        end

        2'b01: begin // write_to_fifo
            write_req_d <= 1'b0;
        end
        endcase
    end
end


always @(posedge clk) begin
    if(!n_reset) begin
        full <= 1'b0;
        empty <= 1'b1;
        rdptr <= {PTR_SIZE+1{1'b0}};
        wrptr <= {PTR_SIZE+1{1'b0}};
        ready_in <= 1'b1;
    end
    else begin
        casex({write_to_fifo, read_req})
        2'b10: begin // write
            full <= will_full;
            empty <= 1'b0;
            wrptr <= inc_wrptr;
            fifo[wrptr[PTR_SIZE-1:0]] <= data_in_d;
            ready_in <= ~will_full;
        end

        2'b01: begin // read & !empty
            full <= 1'b0;
            empty <= will_empty;
            rdptr <= inc_rdptr;
            ready_in <= 1'b1;
        end

        2'b11: begin // write & read & !empty
            wrptr <= inc_wrptr;
            rdptr <= inc_rdptr;
            fifo[wrptr[PTR_SIZE-1:0]] <= data_in_d;
        end

        2'b00: begin // nop
        end
        endcase
    end
end

assign data_out = fifo[rdptr[PTR_SIZE-1:0]];
assign valid_out = ~empty;

endmodule

