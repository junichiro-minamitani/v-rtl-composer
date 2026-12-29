// Copyright (c) 2017-2026 Junichiro Minamitani
// Supported by Verification Technology Inc.

module WriteBusMaster
#(
    parameter ADDRWIDTH = 32,
    parameter DATAWIDTH = 32,
    parameter IDWIDTH = 4,
    parameter LENWIDTH = 8,
    parameter RESPONSE_CHECK = 0
)
(
    input                    ACLK,
    input                    ARESETn,

    output  reg [IDWIDTH-1:0]     AWID     = {IDWIDTH{1'b0}},
    output  reg [ADDRWIDTH-1:0]   AWADDR   = {ADDRWIDTH{1'b0}},
    output  reg [LENWIDTH-1:0]    AWLEN    = {LENWIDTH{1'b0}},
    output  reg [2:0]             AWSIZE   = {3{1'b0}},
    output  reg [1:0]             AWBURST  = {2{1'b0}},
    output  reg                   AWVALID  = 1'b0,
    input                         AWREADY,

    output  reg [IDWIDTH-1:0]     WID      = {IDWIDTH{1'b0}},
    output      [DATAWIDTH-1:0]   WDATA,
    output  reg [DATAWIDTH/8-1:0] WSTRB    = {DATAWIDTH/8{1'b0}},
    output  reg                   WLAST    = 1'b0,
    output  reg                   WVALID   = 1'b0,
    input                         WREADY,

    input       [IDWIDTH-1:0]     BID,
    input       [1:0]             BRESP,
    input                         BVALID,
    output  reg                   BREADY = 1'b0,

    input                         start_req,
    input                         transaction_enable,
    input   [IDWIDTH-1:0]         id,
    input   [ADDRWIDTH-1:0]       start_address,
    input   [1:0]                 burst_type,
    input   [7:0]                 burst_length,
    input   [31:0]                transfer_length,
    output  reg                   stop = 1'b0,
    output                        id_match,
    output  reg                   no_response_error = 1'b0,
    output  reg                   transfer_not_complete_error = 1'b0
);

localparam WORDSIZE = DATAWIDTH/8;
localparam WORDADDR = $clog2(WORDSIZE);

localparam [3:0] BURSTSIZE = DATAWIDTH/8;

localparam INIT = 3'b000;
localparam IDLE = 3'b001;
localparam ADDR = 3'b010;
localparam DATA = 3'b011;
localparam RESP = 3'b100;

reg  [2:0]              state = INIT;

reg                     next_data = 1'b0;
reg  [31:0]             transfer_count = 32'd0;
reg  [LENWIDTH-1:0]     burst_count = {LENWIDTH{1'b0}};
reg  [15:0]             burst_byte_length = 16'd0;
reg                     response_check;


assign id_match = BVALID && (id == BID);

always @(posedge ACLK) begin
    if(!ARESETn) begin
        state    <= INIT;
        AWVALID  <= 1'b0;
        AWID     <= {IDWIDTH{1'b0}};
        AWADDR   <= {ADDRWIDTH{1'b0}};
        AWLEN    <= {LENWIDTH{1'b0}};
        AWSIZE   <= {3{1'b0}};
        AWBURST  <= {2{1'b0}};

        WVALID   <= 1'b0;
        WID      <= {IDWIDTH{1'b0}};
        WSTRB    <= {DATAWIDTH/8{1'b0}};
        WLAST    <= 1'b0;
        transfer_count <= 32'd0;
        burst_count <= {LENWIDTH{1'b0}};
        burst_byte_length <= 16'd0;
        next_data <= 1'b0;

        BREADY   <= 1'b0;
        response_check <= 1'b0;
        no_response_error <= 1'b0;
        stop <= 1'b0;
    end
    else begin
        case(state)
        INIT: begin
            if(start_req) begin
                state <= IDLE;
                AWID     <= id;
                WID      <= id;
                AWADDR   <= {start_address[ADDRWIDTH-1:WORDADDR],{WORDADDR{1'b0}}};
                AWSIZE   <= BURSTSIZE;
                AWBURST  <= burst_type;
                AWLEN    <= burst_length[LENWIDTH-1:0] - 1'b1;
                burst_byte_length <= burst_length << WORDADDR;
                transfer_count <= transfer_length;
                stop <= 1'b0;
            end
            AWVALID  <= 1'b0;
            WVALID   <= 1'b0;
            BREADY   <= 1'b0;
            next_data <= 1'b0;
            response_check <= 1'b0;
            no_response_error <= 1'b0;
            transfer_not_complete_error <= 1'b0;
        end

        IDLE: begin
            if(transaction_enable) begin
                state <= ADDR;
                AWVALID  <= 1'b1;
            end
            WVALID   <= 1'b0;
            BREADY   <= 1'b0;
            next_data <= 1'b0;
            response_check <= 1'b0;
        end

        ADDR: begin
            if(AWREADY) begin
                state <= DATA;
                AWVALID  <= 1'b0;
                AWADDR   <= AWADDR + burst_byte_length;

                WVALID <= 1'b1;
                WSTRB <= {DATAWIDTH/8{1'b1}};
                burst_count <= AWLEN;
                if(AWLEN == {LENWIDTH{1'b0}}) begin
                    WLAST <= 1'b1;
                end
                else begin
                    WLAST <= 1'b0;
                end
                next_data <= 1'b1;
            end

            if(!transaction_enable) begin
                response_check <= 1'b1;
            end
            else if(RESPONSE_CHECK && response_check && transaction_enable && transfer_count != 32'd0) begin
                no_response_error <= 1'b1;
            end

            if(start_req) begin
                transfer_not_complete_error <= 1'b1;
            end
        end

        DATA: begin
            if(WREADY) begin
                if(WLAST) begin
                    state <= RESP;
                    BREADY <= 1'b1;
                    WVALID <= 1'b0;
                    WLAST <= 1'b0;
                    next_data <= 1'b0;
                end
                else begin
                    WVALID <= 1'b1;
                    WSTRB <= {DATAWIDTH/8{1'b1}};
                    next_data <= 1'b1;
                    burst_count <= burst_count - 1'd1;
                    if(burst_count == {{LENWIDTH-1{1'b0}},1'b1}) begin
                        WLAST <= 1'b1;
                    end
                end
            end
            else begin
                next_data <= 1'b0;
            end

            if(!transaction_enable) begin
                response_check <= 1'b1;
            end
            else if(RESPONSE_CHECK && response_check && transaction_enable && transfer_count != 32'd0) begin
                no_response_error <= 1'b1;
            end

            if(start_req) begin
                transfer_not_complete_error <= 1'b1;
            end
        end

        RESP: begin
            if(BREADY && BVALID && id_match) begin
                if(transfer_count == 32'd0) begin
                    state <= INIT;
                    stop <= 1'b1;
                end
                else begin
                    if(transaction_enable) begin
                        state <= ADDR;
                        AWVALID  <= 1'b1;
                    end
                    else begin
                        state <= IDLE;
                    end
                    transfer_count <= transfer_count - 32'd1;
                end
                BREADY <= 1'b0;
            end
            else begin
                if(!transaction_enable) begin
                    response_check <= 1'b1;
                end
                else if(RESPONSE_CHECK && response_check && transaction_enable && transfer_count != 32'd0) begin
                    no_response_error <= 1'b1;
                end

                if(start_req) begin
                    transfer_not_complete_error <= 1'b1;
                end
            end
        end
        endcase
    end
end

wire adr_wen = AWREADY & AWVALID;

dgen #(.DATAWIDTH(DATAWIDTH))
i_dgen (
    .clk        (ACLK       ),
    .n_reset    (ARESETn    ),
    .wr         (adr_wen    ),
    .data_in    (AWADDR     ),
    .rd         (next_data  ),
    .data_out   (WDATA      )
);

endmodule
