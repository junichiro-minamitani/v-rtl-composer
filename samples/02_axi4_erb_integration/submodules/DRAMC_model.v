// Copyright (c) 2017-2026 Junichiro Minamitani
// Supported by Verification Technology Inc.

module DRAMC_model
#(
    parameter IDWIDTH = 7,
    parameter ADDRWIDTH = 32,
    parameter DATAWIDTH = 32,
    parameter AXI3 = 0,
    parameter LENWIDTH = (AXI3 ? 4 : 8),
    parameter CAMDEPTH = 8,
    parameter PAGEMASK = 32'hffffc000,
    parameter LATENCY_COUNTER_WIDTH = 8,
    parameter CAS_LATENCY =   8'd5,
    parameter RAS_LATENCY =   8'd10,
    parameter READ_WRITE_TAT = 8'd20
)
(
    input                         ACLK,
    input                         ARESETn,

    input  [IDWIDTH-1:0]          AWID,
    input  [ADDRWIDTH-1:0]        AWADDR,
    input  [LENWIDTH-1:0]         AWLEN,
    input  [2:0]                  AWSIZE,
    input  [1:0]                  AWBURST,
    input                         AWVALID,
    output                        AWREADY,

    input  [IDWIDTH-1:0]          WID, // WID == AWID if AXI4
    input  [DATAWIDTH-1:0]        WDATA,
    input  [DATAWIDTH/8-1:0]      WSTRB,
    input                         WLAST,
    input                         WVALID,
    output                        WREADY,

    output     [IDWIDTH-1:0]      BID,
    output     [1:0]              BRESP,
    output                        BVALID,
    input                         BREADY,

    input  [IDWIDTH-1:0]          ARID,
    input  [ADDRWIDTH-1:0]        ARADDR,
    input  [LENWIDTH-1:0]         ARLEN,
    input  [2:0]                  ARSIZE,
    input  [1:0]                  ARBURST,
    input                         ARVALID,
    output                        ARREADY,

    output reg [IDWIDTH-1:0]      RID    = {IDWIDTH{1'b0}},
    output     [DATAWIDTH-1:0]    RDATA,
    output     [1:0]              RRESP,
    output reg                    RLAST  = 1'b0,
    output reg                    RVALID = 1'b0,
    input                         RREADY,

    output reg                    data_error = 1'b0
);


localparam ATTRWIDTH = IDWIDTH + LENWIDTH + 3 + 2;


reg [ADDRWIDTH-1:0] current_address = {ADDRWIDTH{1'b0}};
wire read_address_cam_hit;
wire write_address_cam_hit;
reg  read_accepted = 1'b0;
reg  write_accepted = 1'b0;

wire read_address_cam_valid;
wire write_address_cam_valid;
wire [ADDRWIDTH-1:0] read_addr_cam_out;
wire [ADDRWIDTH-1:0] write_addr_cam_out;
wire [ATTRWIDTH-1:0] read_attr_cam_out;
wire [ATTRWIDTH-1:0] write_attr_cam_out;


// Read Address Channel

CAFIFO #(
        .KEY_WIDTH(ADDRWIDTH),
        .DATA_WIDTH(ATTRWIDTH),
        .NUM_OF_ENTRIES(CAMDEPTH),
        .KEY_COMPARE_MASK(PAGEMASK)
    )
    ReadRequestCAM (
        .clk(ACLK),
        .n_reset(ARESETn),
        .key_in(ARADDR),
        .data_in({ARID,ARLEN,ARSIZE,ARBURST}),
        .valid_in(ARVALID),
        .ready_in(ARREADY),

        .search_key(current_address),
        .key_hit(read_address_cam_hit),
        .valid_out(read_address_cam_valid),
        .read_accepted(read_accepted),

        .key_out(read_addr_cam_out),
        .data_out(read_attr_cam_out)
);

// Write Address Channel

wire  [IDWIDTH-1:0]      WriteAddrFifo_AWID;
wire  [ADDRWIDTH-1:0]    WriteAddrFifo_AWADDR;
wire  [LENWIDTH-1:0]     WriteAddrFifo_AWLEN;
wire  [2:0]              WriteAddrFifo_AWSIZE;
wire  [1:0]              WriteAddrFifo_AWBURST;
wire                     WriteAddrFifo_AWVALID;
wire                     WriteAddrFifo_AWREADY;
wire  write_addr_cam_valid;
wire  write_addr_cam_ready;
wire  write_addr_datacheck_valid;
wire  write_addr_datacheck_ready;
wire  write_resp_fifo_valid;
wire  write_resp_fifo_ready;
wire  write_resp_valid;

wire  [IDWIDTH-1:0]     WriteDataFifo_WID;
wire  [DATAWIDTH-1:0]   WriteDataFifo_WDATA;
wire  [DATAWIDTH/8-1:0] WriteDataFifo_WSTRB;
wire                    WriteDataFifo_WLAST;
wire                    WriteDataFifo_WREADY;
wire                    WriteDataFifo_WVALID;

wire                    write_addr_fifo_datacheck_valid;
wire                    write_addr_fifo_datacheck_ready;

wire  [DATAWIDTH-1:0]   writeAddrDatacheck_AWADDR;

AFIFO #(.DATAWIDTH(IDWIDTH+ADDRWIDTH+LENWIDTH+3+2), .FIFODEPTH(4))
    WriteAddressFifo (
        .clk        (ACLK                                   ),
        .n_reset    (ARESETn                                ),
        .valid_in   (AWVALID                                ),
        .data_in    ({AWID, AWADDR, AWLEN, AWSIZE, AWBURST} ),
        .ready_in   (AWREADY                                ),

        .ready_out  (WriteAddrFifo_AWREADY                  ),
        .data_out   ({WriteAddrFifo_AWID, WriteAddrFifo_AWADDR, WriteAddrFifo_AWLEN, WriteAddrFifo_AWSIZE, WriteAddrFifo_AWBURST}   ),
        .valid_out  (WriteAddrFifo_AWVALID                  ),
        .full       (                                       )
);


Splitter #(.NUM_OF_BRANCH(2)) WriteAddressRequestSplitter (
        .clk        (ACLK                   ),
        .n_reset    (ARESETn                ),
        .valid_in   (WriteAddrFifo_AWVALID  ),
        .ready_in   (WriteAddrFifo_AWREADY  ),
        .valid_out  ({write_addr_cam_valid, write_addr_fifo_datacheck_valid}    ),
        .ready_out  ({write_addr_cam_ready, write_addr_fifo_datacheck_ready}    )
);


// Write Address Request CAM

CAFIFO #(
        .KEY_WIDTH          (ADDRWIDTH  ),
        .DATA_WIDTH         (ATTRWIDTH  ),
        .NUM_OF_ENTRIES     (CAMDEPTH   ),
        .KEY_COMPARE_MASK   (PAGEMASK   )
    )
    WriteRequestCAM (
        .clk            (ACLK                   ),
        .n_reset        (ARESETn                ),
        .key_in         (WriteAddrFifo_AWADDR   ),
        .data_in        ({WriteAddrFifo_AWID, WriteAddrFifo_AWLEN, WriteAddrFifo_AWSIZE, WriteAddrFifo_AWBURST} ),
        .valid_in       (write_addr_cam_valid   ),
        .ready_in       (write_addr_cam_ready   ),

        .search_key     (current_address        ),
        .key_hit        (write_address_cam_hit  ),
        .read_accepted  (write_accepted         ),

        .valid_out      (write_address_cam_valid),
        .key_out        (write_addr_cam_out     ),
        .data_out       (write_attr_cam_out     )
);


// Write Data Channel

DFIFO #(.DATAWIDTH(IDWIDTH+DATAWIDTH+DATAWIDTH/8+1), 
        .FIFODEPTH(128))
    WriteDataFifo (
        .clk        (ACLK                       ),
        .n_reset    (ARESETn                    ),
        .valid_in   (WVALID                     ),
        .data_in    ({WID,WDATA,WSTRB,WLAST}    ),
        .ready_in   (WREADY                     ),
        .ready_out  (WriteDataFifo_WREADY       ),
        .data_out   ({WriteDataFifo_WID,WriteDataFifo_WDATA,WriteDataFifo_WSTRB,WriteDataFifo_WLAST}    ),
        .valid_out  (WriteDataFifo_WVALID       )
);


// write data checker

AFIFO #(.DATAWIDTH(ADDRWIDTH), .FIFODEPTH(4))
    WirteAddressFifo_forDataCheck (
        .clk        (ACLK                               ),
        .n_reset    (ARESETn                            ),
        .valid_in   (write_addr_fifo_datacheck_valid    ),
        .data_in    (WriteAddrFifo_AWADDR               ),
        .ready_in   (write_addr_fifo_datacheck_ready    ),

        .ready_out  (write_addr_datacheck_ready         ),
        .data_out   (writeAddrDatacheck_AWADDR          ),
        .valid_out  (write_addr_datacheck_valid         ),
        .full       (                                   )
);


WriteReqSync
    WriteChannelSynchronizer (
        .clk            (ACLK                       ),
        .n_reset        (ARESETn                    ),

        .addr_valid_in  (write_addr_datacheck_valid ),
        .addr_ready_in  (write_addr_datacheck_ready ),
        .addr_slave_sel (1'b1                       ),

        .data_valid_in  (WriteDataFifo_WVALID       ),
        .data_last_in   (WriteDataFifo_WLAST        ),
        .data_ready_in  (WriteDataFifo_WREADY       ),

        .arbt_valid_in  (                           ),
        .arbt_last_in   (                           ),
        .arbt_ready_in  (1'b1                       ),
        .arbt_ready_out (                           ),

        .addr_valid_out (                           ),
        .addr_ready_out (1'b1                       ),

        .data_valid_out (write_resp_valid           ),
        .data_last_out  (write_resp_last            ),
        .data_ready_out (write_resp_fifo_ready      )
);


wire wen_addr = write_addr_datacheck_valid & write_addr_datacheck_ready;
wire data_compare = WriteDataFifo_WVALID & WriteDataFifo_WREADY;

wire [DATAWIDTH-1:0] expected_data;


dgen #(.DATAWIDTH(DATAWIDTH))
wdata_gen (
    .clk        (ACLK                       ),
    .n_reset    (ARESETn                    ),
    .wr         (wen_addr                   ),
    .data_in    (writeAddrDatacheck_AWADDR  ),
    .rd         (data_compare               ),
    .data_out   (expected_data              )
);


always @(posedge ACLK) begin
    if(!ARESETn) begin
        data_error <= 1'b0;
    end
    else begin
        if(data_compare) begin
            data_error <= (expected_data != WriteDataFifo_WDATA);
        end
        else begin
            data_error <= 1'b0;
        end
    end
end


// Write Response Channel

assign write_resp_fifo_valid = write_resp_valid & write_resp_last;

AFIFO #(.DATAWIDTH(IDWIDTH), .FIFODEPTH(4))
    WriteResponseFifo (
        .clk        (ACLK                   ),
        .n_reset    (ARESETn                ),
        .valid_in   (write_resp_fifo_valid  ),
        .data_in    (WriteDataFifo_WID      ),
        .ready_in   (write_resp_fifo_ready  ),
        .ready_out  (BREADY                 ),
        .data_out   (BID                    ),
        .valid_out  (BVALID                 ),
        .full       (                       )
);

assign  BRESP = 2'b00; // OKAY


// DRAM Read / Write access arbiteration

localparam NOP      = 2'b00;
localparam READ_OP  = 2'b01;
localparam WRITE_OP = 2'b10;
localparam NULL_OP  = 2'b11; //never activate, just avoid latch and pass lint

reg [1:0] current_operation_mode = NOP;
reg [LATENCY_COUNTER_WIDTH-1:0] latency_counter = {LATENCY_COUNTER_WIDTH{1'b0}};
wire read_response_ready;

always @(*) begin
    if(latency_counter == {LATENCY_COUNTER_WIDTH{1'b0}}) begin
        case(current_operation_mode)
        NOP,
        READ_OP: begin
            if(read_address_cam_valid && read_response_ready) begin
                read_accepted = 1'b1;
                write_accepted = 1'b0;
            end
            else if(write_address_cam_valid) begin
                read_accepted = 1'b0;
                write_accepted = 1'b1;
            end
            else begin
                read_accepted = 1'b0;
                write_accepted = 1'b0;
            end
        end

        WRITE_OP: begin
            if(write_address_cam_valid) begin
                read_accepted = 1'b0;
                write_accepted = 1'b1;
            end
            else if(read_address_cam_valid && read_response_ready) begin
                read_accepted = 1'b1;
                write_accepted = 1'b0;
            end
            else begin
                read_accepted = 1'b0;
                write_accepted = 1'b0;
            end
        end

        NULL_OP: begin
            read_accepted = 1'b0;
            write_accepted = 1'b0;
        end
        endcase
    end
    else begin
        read_accepted = 1'b0;
        write_accepted = 1'b0;
    end
end


always @(posedge ACLK) begin
    if(!ARESETn) begin
        current_address <= {ADDRWIDTH{1'b0}};
        current_operation_mode <= NOP;
        latency_counter <= {LATENCY_COUNTER_WIDTH{1'b0}};
    end
    else begin
        if(read_accepted) begin
            current_address <= read_addr_cam_out;
            current_operation_mode <= READ_OP;

            case(current_operation_mode)
            NOP: begin
                latency_counter <= READ_WRITE_TAT;
            end

            READ_OP: begin
                if(read_address_cam_hit)
                    latency_counter <= CAS_LATENCY;
                else
                    latency_counter <= RAS_LATENCY;
            end

            WRITE_OP: begin
                latency_counter <= READ_WRITE_TAT;
            end
            endcase
        end
        else if(write_accepted) begin
            current_address <= write_addr_cam_out;
            current_operation_mode <= WRITE_OP;

            case(current_operation_mode)
            NOP: begin
                latency_counter <= READ_WRITE_TAT;
            end

            READ_OP: begin
                latency_counter <= READ_WRITE_TAT;
            end

            WRITE_OP: begin
                if(write_address_cam_hit)
                    latency_counter <= CAS_LATENCY;
                else
                    latency_counter <= RAS_LATENCY;
            end
            endcase
        end
        else begin
            if(latency_counter != {LATENCY_COUNTER_WIDTH{1'b0}}) begin
                latency_counter <= latency_counter - 1'b1;
            end
        end
    end
end


// DRAM Read Pipeline

wire read_response_fifo_ready_in;
wire read_response_fifo_valid_in;

wire [ADDRWIDTH-1:0] read_response_addr_in;
wire [ATTRWIDTH-1:0] read_response_attr_in;

AFIFO #(.DATAWIDTH(ADDRWIDTH+IDWIDTH+LENWIDTH+3+2), .FIFODEPTH(4))
    DramReadPipelineFifo (
        .clk        (ACLK                                       ),
        .n_reset    (ARESETn                                    ),
        .valid_in   (read_accepted                              ),
        .data_in    ({read_addr_cam_out, read_attr_cam_out}     ),
        .ready_in   (read_response_ready                        ),

        .ready_out  (read_response_fifo_ready_in                ),
        .data_out   ({read_response_addr_in,read_response_attr_in}  ),
        .valid_out  (read_response_fifo_valid_in                ),
        .full       (                                           )
);


// Read Data Channel

wire                 read_data_ready;
wire                 read_data_valid;
wire [ADDRWIDTH-1:0] read_data_addr;
wire [IDWIDTH-1:0]   read_data_id;
wire [LENWIDTH-1:0]  read_data_len;
wire [2:0]           read_data_size;
wire [1:0]           read_data_burst;

localparam RD_CH_STATE_READY = 1'b0;
localparam RD_CH_STATE_RDATA = 1'b1;

reg  read_data_ch_state = RD_CH_STATE_READY;
reg  [8:0] read_data_count = 9'd0;

AFIFO #(.DATAWIDTH(ADDRWIDTH+IDWIDTH+LENWIDTH+3+2), .FIFODEPTH(4))
    ReadResponseFifo (
        .clk        (ACLK                           ),
        .n_reset    (ARESETn                        ),
        .valid_in   (read_response_fifo_valid_in    ),
        .data_in    ({read_response_addr_in, read_response_attr_in}                                 ),
        .ready_in   (read_response_fifo_ready_in    ),

        .ready_out  (read_data_ready                ),
        .data_out   ({read_data_addr, read_data_id, read_data_len, read_data_size, read_data_burst} ),
        .valid_out  (read_data_valid                ),
        .full       (                               )
);


always @(posedge ACLK) begin
    if(!ARESETn) begin
        read_data_ch_state <= RD_CH_STATE_READY;
        RVALID <= 1'b0;
        read_data_count <= 9'd0;
        RID <= {IDWIDTH{1'b0}};
        RLAST <= 1'b0;
    end
    else begin
        case(read_data_ch_state)
        RD_CH_STATE_READY: begin
            if(read_data_valid && read_data_ready) begin
                read_data_ch_state <= RD_CH_STATE_RDATA;
                RVALID <= 1'b1;
                RID <= read_data_id;
                read_data_count <= read_data_len;
                if(read_data_len == {LENWIDTH{1'b0}})
                    RLAST <= 1'b1;
                else
                    RLAST <= 1'b0;
            end
            else begin
                RLAST <= 1'b0;
            end
        end

        RD_CH_STATE_RDATA: begin
            if(RREADY) begin
                if(read_data_count == 9'd0) begin
                    read_data_ch_state <= RD_CH_STATE_READY;
                    RVALID <= 1'b0;
                end

                if(read_data_count == 9'd1) begin
                    RLAST <= 1'b1;
                end
                else begin
                    RLAST <= 1'b0;
                end

                read_data_count <= read_data_count - 1'b1;
            end
        end
        endcase
    end
end

assign read_data_ready = ~RVALID;


wire set_read_data_addr = read_data_valid & read_data_ready;
wire next_read_data = (read_data_ch_state == RD_CH_STATE_RDATA) && RREADY && RVALID;

dgen #(.DATAWIDTH(DATAWIDTH))
rdata_gen (
    .clk        (ACLK               ),
    .n_reset    (ARESETn            ),
    .wr         (set_read_data_addr ),
    .data_in    (read_data_addr     ),
    .rd         (next_read_data     ),
    .data_out   (RDATA              )
);


assign RRESP = 2'b00;   //OKAY

endmodule
