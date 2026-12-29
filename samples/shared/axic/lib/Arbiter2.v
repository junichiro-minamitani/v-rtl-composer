// Copyright (c) 2017-2026 Junichiro Minamitani
// Supported by Verification Technology Inc.

module Arbiter2
#(
    parameter NUM_OF_REQ = 8
)
(
    input                                       clk,
    input                                       n_reset,
    input  [NUM_OF_REQ-1:0]                     valid_in,
    input  [NUM_OF_REQ-1:0]                     last_in,
    output [NUM_OF_REQ-1:0]                     ready_in,
    output [NUM_OF_REQ-1:0]                     select_in,
    input                                       ready_out,
    input  [$clog2(NUM_OF_REQ)*NUM_OF_REQ-1:0]  lowest_priority_in,
    input                                       change_priority
);

wire [NUM_OF_REQ-1:0] request;
reg  [NUM_OF_REQ-1:0] priority_level [NUM_OF_REQ-1:0];
wire [NUM_OF_REQ-1:0] transpose_request [NUM_OF_REQ-1:0];
wire [NUM_OF_REQ-1:0] reordered_request;
wire [NUM_OF_REQ-1:0] prioritized_enable [NUM_OF_REQ-1:0];
wire [NUM_OF_REQ-1:0] transpose_prioritized_enable [NUM_OF_REQ-1:0];
wire [NUM_OF_REQ-1:0] reordered_prioritized_enable;
wire [NUM_OF_REQ-1:0] pre_accept_req;
wire [NUM_OF_REQ-1:0] transpose_reordered_pre_accept_req [NUM_OF_REQ-1:0];
wire [NUM_OF_REQ-1:0] reordered_pre_accept_req;
reg  [NUM_OF_REQ-1:0] accepted_req;
reg  [NUM_OF_REQ-1:0] lowest_priority [NUM_OF_REQ-1:0];
wire [NUM_OF_REQ-1:0] transpose_accepted_req [NUM_OF_REQ-1:0];
wire [NUM_OF_REQ-1:0] transpose_lowest_priority [NUM_OF_REQ-1:0];
wire [NUM_OF_REQ-1:0] reordered_accepted_req;
wire [NUM_OF_REQ-1:0] reordered_lowest_priority;
wire [NUM_OF_REQ-1:0] reordered_higher_priority_range;
wire [NUM_OF_REQ-1:0] reordered_rotate_range [NUM_OF_REQ-1:0];
wire [NUM_OF_REQ-1:0] transpose_reordered_rotate_range [NUM_OF_REQ-1:0];
wire [NUM_OF_REQ-1:0] rotate_range;
wire idle;
wire end_of_transaction;

reg change_priority_d;

always @(posedge clk) begin
    if(!n_reset) begin
        change_priority_d <= 1'b0;
    end
    else begin
        if(change_priority) begin
            change_priority_d <= 1'b1;
        end
        else if(end_of_transaction || idle) begin
            change_priority_d <= 1'b0;
        end
    end
end


assign request = valid_in ^ (valid_in & last_in & ready_in);

genvar x,y;
generate
    for(y=0; y<NUM_OF_REQ; y=y+1) begin : blk1
        for(x=0; x<NUM_OF_REQ; x=x+1) begin : blk2
            assign transpose_request[x][y] = request[y] & priority_level[y][x];
        end
    end

    for(x=0; x<NUM_OF_REQ; x=x+1) begin : blk3
        assign reordered_request[x] = |transpose_request[x];
    end

    for(y=0; y<NUM_OF_REQ; y=y+1) begin : blk4
        assign prioritized_enable[y] = {{NUM_OF_REQ-y{1'b1}}, {y{~reordered_request[y]}}};
    end

    for(y=0; y<NUM_OF_REQ; y=y+1) begin : blk5
        for(x=0; x<NUM_OF_REQ; x=x+1) begin : blk6
            assign transpose_prioritized_enable[x][y] = prioritized_enable[y][x];
        end
    end

    for(x=0; x<NUM_OF_REQ; x=x+1) begin : blk7
        assign reordered_prioritized_enable[x] = &transpose_prioritized_enable[x];
        assign reordered_pre_accept_req[x] = reordered_request[x] & reordered_prioritized_enable[x];
    end

    for(y=0; y<NUM_OF_REQ; y=y+1) begin : blk8
        for(x=0; x<NUM_OF_REQ; x=x+1) begin : blk9
            assign transpose_reordered_pre_accept_req[y][x] = reordered_pre_accept_req[x] & priority_level[y][x];
        end
    end

    for(x=0; x<NUM_OF_REQ; x=x+1) begin : blk10
        assign pre_accept_req[x] = |transpose_reordered_pre_accept_req[x];
    end

    always @(posedge clk) begin
        if(!n_reset) begin
            accepted_req <= {NUM_OF_REQ{1'b0}};
        end
        else begin
            if(valid_in & ready_in) begin
                if(idle || end_of_transaction) begin
                    accepted_req <= pre_accept_req;
                end
            end
            else if(|accepted_req == 1'b0) begin
                accepted_req <= pre_accept_req;
            end
        end
    end

    assign select_in = accepted_req;
    assign ready_in = accepted_req & {NUM_OF_REQ{ready_out}};

    assign end_of_transaction = |(ready_in & valid_in & last_in);
    assign idle = ~(|reordered_pre_accept_req);


    for(y=0; y<NUM_OF_REQ; y=y+1) begin : blk21
        for(x=0; x<NUM_OF_REQ; x=x+1) begin : blk22
            assign transpose_accepted_req[x][y] = accepted_req[y] & priority_level[y][x];
            assign transpose_lowest_priority[x][y] = accepted_req[y] & lowest_priority[y][x];
        end
    end


    for(x=0; x<NUM_OF_REQ; x=x+1) begin : blk23
        assign reordered_accepted_req[x] = |transpose_accepted_req[x];
        assign reordered_lowest_priority[x] = |transpose_lowest_priority[x];
        assign reordered_higher_priority_range[x] = |reordered_lowest_priority[x:0];
    end

    for(y=0; y<NUM_OF_REQ; y=y+1) begin : blk11
        assign reordered_rotate_range[y] = {{NUM_OF_REQ-y{1'b0}},{y{reordered_accepted_req[y]}}} & reordered_higher_priority_range;
    end

    for(y=0; y<NUM_OF_REQ; y=y+1) begin : blk12
        for(x=0; x<NUM_OF_REQ; x=x+1) begin : blk13
            assign transpose_reordered_rotate_range[x][y] = reordered_rotate_range[y][x];
        end
    end

    for(y=0; y<NUM_OF_REQ; y=y+1) begin : blk14
        assign rotate_range[y] = |transpose_reordered_rotate_range[y];
    end

    for(y=0; y<NUM_OF_REQ; y=y+1) begin : blk15
    //  initial begin
    //      priority_level[y] <= {1'b1,{NUM_OF_REQ-1{1'b0}}} >> y;
    //      lowest_priority[y] = {{NUM_OF_REQ-1{1'b0}},1'b1};
    //  end

        always @(posedge clk) begin
            if(!n_reset) begin
                priority_level[y] <= {1'b1,{NUM_OF_REQ-1{1'b0}}} >> y;
                lowest_priority[y] <= {{NUM_OF_REQ-1{1'b0}},1'b1};
            end
            else begin
                if(change_priority_d && (end_of_transaction || idle)) begin
                    priority_level[y] <= {1'b1,{NUM_OF_REQ-1{1'b0}}} >> y;
                    lowest_priority[y] <= {{NUM_OF_REQ-1{1'b0}},1'b1} << lowest_priority_in[$clog2(NUM_OF_REQ)*(y+1)-1: $clog2(NUM_OF_REQ)*y];
                end
                else if(end_of_transaction) begin
                    if(accepted_req[y]) begin
                        priority_level[y] <= lowest_priority[y];
                    end
                    else if(rotate_range & priority_level[y]) begin
                        priority_level[y] <= priority_level[y] << 1;
                    end
                end
            end
        end

    end

endgenerate

endmodule
