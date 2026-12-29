// Copyright (c) 2017-2026 Junichiro Minamitani
// Supported by Verification Technology Inc.

module DPRAM
#(
  parameter WIDTH = 32,
  parameter WORDS = 1024,
  parameter LATENCY = 2
)
(
  input  clk,
  input  [$clog2(WORDS)-1:0] waddr,
  input  [WIDTH-1:0] wdata,
  input  wen,
  input  [$clog2(WORDS)-1:0] raddr,
  output [WIDTH-1:0] rdata
);

localparam MAX_LATENCY = 2;

reg [WIDTH-1:0] mem [WORDS-1:0];
reg [WIDTH-1:0] rdata_latency [MAX_LATENCY-1:0];

always @(posedge clk)
begin
  if(wen) begin
    mem[waddr] <= wdata;
  end
end

integer i;

always @(posedge clk)
begin
    rdata_latency[0] <= mem[raddr];
    for(i=0; i<MAX_LATENCY-1; i=i+1) begin
      rdata_latency[i+1] <= rdata_latency[i];
    end
end

assign rdata = rdata_latency[LATENCY-1];

endmodule

