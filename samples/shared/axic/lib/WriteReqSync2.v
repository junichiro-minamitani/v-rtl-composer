// Copyright (c) 2017-2026 Junichiro Minamitani
// Supported by Verification Technology Inc.

module WriteReqSync2
#(
    parameter   SLAVE_NUM = 1
)
(
    input                   clk,
    input                   n_reset,

    input                   addr_valid_in,
    output                  addr_ready_in,
    input  [SLAVE_NUM-1:0]  addr_slave_sel,

    input                   data_valid_in,
    input                   data_last_in,
    output                  data_ready_in,

    output [SLAVE_NUM-1:0]  arbt_valid_in,
    output [SLAVE_NUM-1:0]  arbt_last_in,
    input  [SLAVE_NUM-1:0]  arbt_ready_in,
    input  [SLAVE_NUM-1:0]  arbt_select_in,
    output [SLAVE_NUM-1:0]  arbt_ready_out,

    output [SLAVE_NUM-1:0]  addr_valid_out,
    input  [SLAVE_NUM-1:0]  addr_ready_out,
    output [SLAVE_NUM-1:0]  data_valid_out,
    output [SLAVE_NUM-1:0]  data_last_out,
    input  [SLAVE_NUM-1:0]  data_ready_out
);

localparam ADDR_PHASE = 1'b0;
localparam DATA_PHASE = 1'b1;

reg  state = ADDR_PHASE;
reg  [SLAVE_NUM-1:0] data_slave_sel = {SLAVE_NUM{1'b0}};

assign addr_ready_in   = (state == ADDR_PHASE) ? |(addr_slave_sel & arbt_ready_in) : 1'b0;
assign data_ready_in   = (state == DATA_PHASE) ? |(data_slave_sel & arbt_ready_in) : 1'b0;

assign arbt_valid_in   = (state == ADDR_PHASE) ? addr_slave_sel & {SLAVE_NUM{addr_valid_in}} : data_slave_sel;
assign arbt_last_in    = (state == DATA_PHASE) ? data_slave_sel & {SLAVE_NUM{data_valid_in & data_last_in}}  : {SLAVE_NUM{1'b0}};
assign arbt_ready_out  = (state == ADDR_PHASE) ? addr_ready_out : data_ready_out;

assign addr_valid_out  = (state == ADDR_PHASE) ? arbt_select_in & addr_slave_sel & {SLAVE_NUM{addr_valid_in}} : {SLAVE_NUM{1'b0}};
assign data_valid_out  = (state == DATA_PHASE) ? arbt_select_in & data_slave_sel & {SLAVE_NUM{data_valid_in}} : {SLAVE_NUM{1'b0}};
assign data_last_out   = (state == DATA_PHASE) ? arbt_select_in & data_slave_sel & {SLAVE_NUM{data_last_in}}  : {SLAVE_NUM{1'b0}};


always @(posedge clk) begin
    if(!n_reset) begin
        state <= ADDR_PHASE;
        data_slave_sel <= {SLAVE_NUM{1'b0}};
    end
    else begin
        case(state)
        ADDR_PHASE: 
            if(addr_valid_in && addr_ready_in && (|(arbt_ready_in & addr_ready_out & addr_valid_out))) begin
                state <= DATA_PHASE;
                data_slave_sel <= addr_slave_sel;
            end

        DATA_PHASE: 
            if(data_valid_in && data_last_in && data_ready_in && (|(arbt_ready_in & data_ready_out & data_valid_out))) begin
                state <= ADDR_PHASE;
                data_slave_sel <= {SLAVE_NUM{1'b0}};
            end
        endcase
    end
end

endmodule
