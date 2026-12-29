// Copyright (c) 2017-2026 Junichiro Minamitani
// Supported by Verification Technology Inc.

module CAFIFO
#(
    parameter KEY_WIDTH = 32,
    parameter DATA_WIDTH = 10,
    parameter NUM_OF_ENTRIES = 8,
    parameter KEY_COMPARE_MASK = 32'hffffc000
)
(
    input       clk,
    input       n_reset,
    input       [KEY_WIDTH-1:0]  key_in,
    input       [DATA_WIDTH-1:0] data_in,
    input       valid_in,
    output reg  ready_in,

    input       [KEY_WIDTH-1:0] search_key,
    output      key_hit,
    output      valid_out,
    input       read_accepted,

    output      [KEY_WIDTH-1:0]  key_out,
    output      [DATA_WIDTH-1:0] data_out
);

reg  [KEY_WIDTH-1:0]        key_buffer [NUM_OF_ENTRIES-1:0];
reg  [DATA_WIDTH-1:0]       data_buffer [NUM_OF_ENTRIES-1:0];
reg  [NUM_OF_ENTRIES-1:0]   valid;
reg  [NUM_OF_ENTRIES-1:0]   write_order [NUM_OF_ENTRIES-1:0];

wire [NUM_OF_ENTRIES-1:0]   key_compare_hit;
wire [NUM_OF_ENTRIES-1:0]   transpose_compare_hit [NUM_OF_ENTRIES-1:0];
wire [NUM_OF_ENTRIES-1:0]   reordered_compare_hit;
wire [NUM_OF_ENTRIES-1:0]   prioritized_enable_compare [NUM_OF_ENTRIES-1:0];

wire [NUM_OF_ENTRIES-1:0]   transpose_valid_bit [NUM_OF_ENTRIES-1:0];
wire [NUM_OF_ENTRIES-1:0]   reordered_valid;
wire [NUM_OF_ENTRIES-1:0]   prioritized_enable_valid [NUM_OF_ENTRIES-1:0];

wire [NUM_OF_ENTRIES-1:0]   transpose_prioritized_enable_compare [NUM_OF_ENTRIES-1:0];
wire [NUM_OF_ENTRIES-1:0]   transpose_prioritized_enable_valid [NUM_OF_ENTRIES-1:0];
wire [NUM_OF_ENTRIES-1:0]   transpose_prioritized_enable_empty [NUM_OF_ENTRIES-1:0];

wire [NUM_OF_ENTRIES-1:0]   reordered_read_index_by_compare_hit;
wire [NUM_OF_ENTRIES-1:0]   reordered_read_index_by_valid;
wire [NUM_OF_ENTRIES-1:0]   reordered_read_index;
wire [NUM_OF_ENTRIES-1:0]   reordered_write_index;


wire [NUM_OF_ENTRIES-1:0]   transpose_reordered_read_index_by_compare_hit [NUM_OF_ENTRIES-1:0];
wire [NUM_OF_ENTRIES-1:0]   transpose_reordered_read_index_by_valid [NUM_OF_ENTRIES-1:0];
wire [NUM_OF_ENTRIES-1:0]   transpose_reordered_write_index [NUM_OF_ENTRIES-1:0];

wire [NUM_OF_ENTRIES-1:0]   read_index_by_compare_hit;
wire [NUM_OF_ENTRIES-1:0]   read_index_by_valid;
wire [NUM_OF_ENTRIES-1:0]   read_index;

wire [NUM_OF_ENTRIES-1:0]   prioritized_enable_empty [NUM_OF_ENTRIES-1:0];
wire [NUM_OF_ENTRIES-1:0]   write_index;

wire [NUM_OF_ENTRIES-1:0]   reordered_rotate_range [NUM_OF_ENTRIES-1:0];


localparam COUNTER_WIDTH = $clog2(NUM_OF_ENTRIES);

reg  [COUNTER_WIDTH:0]  data_counter;
wire [COUNTER_WIDTH:0]  inc_data_counter;
wire [COUNTER_WIDTH:0]  dec_data_counter;
reg  full;
reg  empty;
wire will_full;
wire will_empty;

wire write_req;
reg  write_req_d;
wire write_to_buffer;
wire read_from_buffer;

reg  [KEY_WIDTH-1:0]        key_in_d;
reg  [DATA_WIDTH-1:0]       data_in_d;

wire [NUM_OF_ENTRIES-1:0]   transpose_reordered_rotate_range [NUM_OF_ENTRIES-1:0];
wire [NUM_OF_ENTRIES-1:0]   rotate_range;

wire [NUM_OF_ENTRIES-1:0]   pre_key_out [KEY_WIDTH-1:0];
wire [NUM_OF_ENTRIES-1:0]   pre_data_out [DATA_WIDTH-1:0];

/////////////////////////////////////////////////////////////////

assign write_req = ready_in  & valid_in;
assign write_to_buffer  = write_req_d & ~full;
assign read_from_buffer = read_accepted & ~empty;


always @(posedge clk) begin
    if(!n_reset) begin
        key_in_d <= {KEY_WIDTH{1'b0}};
        data_in_d <= {DATA_WIDTH{1'b0}};
        write_req_d <= 1'b0;
    end
    else begin
        casex({write_req, write_to_buffer})
        2'b1?: begin // write_req
            key_in_d <= key_in;
            data_in_d <= data_in;
            write_req_d <= 1'b1;
        end

        2'b01: begin // write_to_read_CAM
            write_req_d <= 1'b0;
        end
        endcase
    end
end


assign inc_data_counter = data_counter + 1'd1;
assign dec_data_counter = data_counter - 1'd1;

assign will_full = (inc_data_counter == NUM_OF_ENTRIES);
assign will_empty = (dec_data_counter == 0);


always @(posedge clk) begin
    if(!n_reset) begin
        full <= 1'b0;
        empty <= 1'b1;
        data_counter <= {COUNTER_WIDTH{1'b0}};
        ready_in <= 1'b1;
    end
    else begin
        case({write_to_buffer, read_from_buffer})
        2'b10: // write
        begin
            empty <= 1'b0;
            full <= will_full;
            data_counter <= inc_data_counter;
            ready_in <= ~will_full;
        end

        2'b01: // read
        begin
            empty <= will_empty;
            full <= 1'b0;
            data_counter <= dec_data_counter;
            ready_in <= 1'b1;
        end

        2'b00, // nop
        2'b11: // write & read
        begin
            // number of data does not change
        end
        endcase
    end
end

/////////////////////////////////////////////////////////////////

genvar x,y;

generate

    for(y=0; y<NUM_OF_ENTRIES; y=y+1) begin : blk1
    //  initial begin
    //      write_order[y] = {{NUM_OF_ENTRIES-1{1'b0}}, 1'b1} << (NUM_OF_ENTRIES-1 - y);
    //      valid[y] = 1'b0;
    //  end

        always @(posedge clk) begin
            if(!n_reset) begin
                write_order[y] <= {{NUM_OF_ENTRIES-1{1'b0}}, 1'b1} << (NUM_OF_ENTRIES-1 - y);
                valid[y] <= 1'b0;
            end
            else begin
                if(write_to_buffer & write_index[y]) begin
                    key_buffer[y] <= key_in_d;
                    data_buffer[y] <= data_in_d;
                    valid[y] <= 1'b1;
                end

                if(read_from_buffer) begin
                    if(read_index[y]) begin
                        valid[y] <= 1'b0;
                        write_order[y] <= {{NUM_OF_ENTRIES-1{1'b0}},1'b1};
                    end
                    else if(rotate_range & write_order[y]) begin
                        write_order[y] <= write_order[y] << 1;
                    end
                end
            end
        end
    end


    for(y=0; y<NUM_OF_ENTRIES; y=y+1) begin : blk2
        assign key_compare_hit[y] = valid [y] && (((key_buffer[y] ^ search_key) & KEY_COMPARE_MASK) == {KEY_WIDTH{1'b0}});
    end

    for(y=0; y<NUM_OF_ENTRIES; y=y+1) begin : blk3
        for(x=0; x<NUM_OF_ENTRIES; x=x+1) begin : blk4
            assign transpose_compare_hit[x][y] = key_compare_hit[y] & write_order[y][x];
            assign transpose_valid_bit[x][y]   = valid[y] & write_order[y][x];
        end
    end

    for(x=0; x<NUM_OF_ENTRIES; x=x+1) begin : blk5
        assign reordered_compare_hit[x] = |transpose_compare_hit[x];
        assign reordered_valid[x]       = |transpose_valid_bit[x];
    end


    for(y=0; y<NUM_OF_ENTRIES; y=y+1) begin : blk6
        assign prioritized_enable_compare[y] = {{NUM_OF_ENTRIES-y{1'b1}}, {y{~reordered_compare_hit[y]}}};
        assign prioritized_enable_valid[y]   = {{NUM_OF_ENTRIES-y{1'b1}}, {y{~reordered_valid[y]}}};
        assign prioritized_enable_empty[y]   = {{NUM_OF_ENTRIES-y{1'b1}}, {y{reordered_valid[y]}}};
        assign reordered_rotate_range[y]     = {{NUM_OF_ENTRIES-y{1'b0}}, {y{reordered_valid[y]}}};
    end

    for(y=0; y<NUM_OF_ENTRIES; y=y+1) begin : blk7
        for(x=0; x<NUM_OF_ENTRIES; x=x+1) begin : blk8
            assign transpose_prioritized_enable_compare[x][y] = prioritized_enable_compare[y][x];
            assign transpose_prioritized_enable_valid[x][y]   = prioritized_enable_valid[y][x];
            assign transpose_prioritized_enable_empty[x][y]   = prioritized_enable_empty[y][x];
        end
    end

    for(x=0; x<NUM_OF_ENTRIES; x=x+1) begin : blk9
        assign reordered_read_index_by_compare_hit[x]  = reordered_compare_hit[x] & (&transpose_prioritized_enable_compare[x]);
        assign reordered_read_index_by_valid[x]        = reordered_valid[x]       & (&transpose_prioritized_enable_valid[x]);
        assign reordered_write_index[x]                = ~reordered_valid[x]      & (&transpose_prioritized_enable_empty[x]);
    end

    for(y=0; y<NUM_OF_ENTRIES; y=y+1) begin : blk10
        for(x=0; x<NUM_OF_ENTRIES; x=x+1) begin : blk11
            assign transpose_reordered_read_index_by_compare_hit[y][x]  = write_order[y][x] & reordered_read_index_by_compare_hit[x];
            assign transpose_reordered_read_index_by_valid[y][x]        = write_order[y][x] & reordered_read_index_by_valid[x];
            assign transpose_reordered_write_index[y][x]                = write_order[y][x] & reordered_write_index[x];
        end
    end

    for(x=0; x<NUM_OF_ENTRIES; x=x+1) begin : blk12
        assign read_index_by_compare_hit[x]  = |transpose_reordered_read_index_by_compare_hit[x];
        assign read_index_by_valid[x]        = |transpose_reordered_read_index_by_valid[x];
        assign write_index[x]                = |transpose_reordered_write_index[x];
    end

    assign key_hit = (key_compare_hit != {NUM_OF_ENTRIES{1'b0}});
    assign read_index  =  key_hit ? read_index_by_compare_hit : read_index_by_valid;
    assign valid_out   = |reordered_read_index_by_valid;

    for(y=0; y<NUM_OF_ENTRIES; y=y+1) begin : blk13
        for(x=0; x<KEY_WIDTH; x=x+1) begin : blk14
            assign pre_key_out[x][y] = read_index[y] & key_buffer[y][x];
        end
    end

    for(x=0; x<KEY_WIDTH; x=x+1) begin : blk15
        assign key_out[x] = |pre_key_out[x];
    end

    for(y=0; y<NUM_OF_ENTRIES; y=y+1) begin : blk16
        for(x=0; x<DATA_WIDTH; x=x+1) begin : blk17
            assign pre_data_out[x][y] = read_index[y] & data_buffer[y][x];
        end
    end

    for(x=0; x<DATA_WIDTH; x=x+1) begin : blk18
        assign data_out[x] = |pre_data_out[x];
    end

    assign reordered_read_index  =  key_hit ? reordered_read_index_by_compare_hit : reordered_read_index_by_valid;

    for(y=0; y<NUM_OF_ENTRIES; y=y+1) begin : blk19
        for(x=0; x<NUM_OF_ENTRIES; x=x+1) begin : blk20
            assign transpose_reordered_rotate_range[x][y] = reordered_read_index[y] & reordered_rotate_range[y][x];
        end
    end
    for(y=0; y<NUM_OF_ENTRIES; y=y+1) begin : blk21
        assign rotate_range[y] = |transpose_reordered_rotate_range[y];
    end

endgenerate


endmodule
