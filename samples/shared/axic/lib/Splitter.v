// Copyright (c) 2017-2026 Junichiro Minamitani
// Supported by Verification Technology Inc.

module Splitter 
#(
    parameter NUM_OF_BRANCH = 2
)
(
    input                       clk,
    input                       n_reset,
    input                       valid_in,
    output                      ready_in,
    output [NUM_OF_BRANCH-1:0]  valid_out,
    input  [NUM_OF_BRANCH-1:0]  ready_out
);

localparam THROUGH        = 2'b00;
localparam WAIT_ALL_READY = 2'b01;
localparam ALL_READY      = 2'b10;

reg [1:0] state = THROUGH;
reg [NUM_OF_BRANCH-1:0] wait_ready  = {NUM_OF_BRANCH{1'b0}};

assign ready_in  = (state == THROUGH) ? &ready_out : (state == ALL_READY);
assign valid_out = (state == THROUGH) ? {NUM_OF_BRANCH{valid_in}} : wait_ready;

always @(posedge clk) begin
    if(!n_reset) begin
        state       <= THROUGH;
        wait_ready  <= {NUM_OF_BRANCH{1'b0}};
    end
    else begin
        case(state)
        THROUGH: begin
            if(valid_in && (&ready_out == 1'b0)) begin
                state      <= WAIT_ALL_READY;
                wait_ready <= ~ready_out;
            end
        end

        WAIT_ALL_READY: begin
            if((wait_ready & ready_out) == wait_ready) begin
                state       <= ALL_READY;
                wait_ready  <= {NUM_OF_BRANCH{1'b0}};
            end
            else begin
                wait_ready <= wait_ready & ~ready_out;
            end
        end

        ALL_READY: begin
            state <= THROUGH;
        end
        endcase
    end
end

endmodule
