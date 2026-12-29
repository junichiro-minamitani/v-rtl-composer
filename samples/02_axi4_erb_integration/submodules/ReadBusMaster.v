// Copyright (c) 2017-2026 Junichiro Minamitani
// Supported by Verification Technology Inc.

module ReadBusMaster
#(
    parameter ADDRWIDTH = 32,
    parameter DATAWIDTH = 32,
    parameter IDWIDTH = 4,
    parameter LENWIDTH = 8,
    parameter RESPONSE_CHECK = 0
)
(
    input                       ACLK,
    input                       ARESETn,

    output  reg [IDWIDTH-1:0]   ARID     = {IDWIDTH{1'b0}},
    output  reg [ADDRWIDTH-1:0] ARADDR   = {ADDRWIDTH{1'b0}},
    output  reg [LENWIDTH-1:0]  ARLEN    = {LENWIDTH{1'b0}},
    output  reg [2:0]           ARSIZE   = {3{1'b0}},
    output  reg [1:0]           ARBURST  = {2{1'b0}},
    output  reg                 ARVALID  = 1'b0,
    input                       ARREADY,

    input       [IDWIDTH-1:0]   RID,
    input       [DATAWIDTH-1:0] RDATA,
    input       [1:0]           RRESP,
    input                       RLAST,
    input                       RVALID,
    output  reg                 RREADY = 1'b0,

    input                       start_req,
    input                       transaction_enable,
    input   [IDWIDTH-1:0]       id,
    input   [ADDRWIDTH-1:0]     start_address,
    input   [31:0]              transfer_length,
    input   [1:0]               burst_type,
    input   [7:0]               burst_length,
    output  reg                 stop = 1'b0,
    output                      id_match,
    output  reg                 resp_error = 1'b0,
    output  reg                 burst_len_error = 1'b0,
    output  reg                 no_response_error = 1'b0,
    output  reg                 transfer_not_complete_error = 1'b0,
    output  reg                 data_error = 1'b0
);

localparam WORDSIZE = DATAWIDTH/8;
localparam WORDADDR = $clog2(WORDSIZE);

localparam [3:0] BURSTSIZE = DATAWIDTH/8;

localparam INIT = 2'b00;
localparam IDLE = 2'b01;
localparam ADDR = 2'b10;
localparam DATA = 2'b11;

reg  [1:0]              state = INIT;

reg                     data_compare = 1'b0;
reg  [31:0]             transfer_count = 32'd0;
reg  [DATAWIDTH-1:0]    read_data = {DATAWIDTH{1'b0}};
wire [DATAWIDTH-1:0]    expected_data;
reg  [LENWIDTH-1:0]     burst_count = {LENWIDTH{1'b0}};
reg  [15:0]             burst_byte_length = 16'd0;
reg                     response_check = 1'b0;

assign id_match = RVALID && (id == RID);

always @(posedge ACLK) begin
    if(!ARESETn) begin
        state    <= INIT;
        ARVALID  <= 1'b0;
        ARID     <= {IDWIDTH{1'b0}};
        ARADDR   <= {ADDRWIDTH{1'b0}};
        ARSIZE   <= {3{1'b0}};
        ARBURST  <= {2{1'b0}};
        ARLEN    <= {LENWIDTH{1'b0}};
        burst_count <= {LENWIDTH{1'b0}};
        burst_byte_length <=  16'd0;
        transfer_count <= 32'd0;
        stop <= 1'b0;

        RREADY   <= 1'b0;
        read_data <= {DATAWIDTH{1'b0}};
        data_compare <= 1'b0;
        resp_error <= 1'b0;
        burst_len_error <= 1'b0;
        response_check <= 1'b0;
        no_response_error <= 1'b0;
        transfer_not_complete_error <= 1'b0;
    end
    else begin
        case(state)
        INIT: begin
            if(start_req) begin
                state <= IDLE;
                ARID     <= id;
                ARADDR   <= {start_address[ADDRWIDTH-1:WORDADDR],{WORDADDR{1'b0}}};
                ARSIZE   <= BURSTSIZE;
                ARBURST  <= burst_type;
                ARLEN    <= burst_length[LENWIDTH-1:0] - 1'b1;
                transfer_count <= transfer_length;
                burst_byte_length <= burst_length << WORDADDR;
                stop <= 1'b0;
            end
            ARVALID  <= 1'b0;
            RREADY   <= 1'b0;
            data_compare <= 1'b0;
            resp_error <= 1'b0;
            burst_len_error <= 1'b0;
            response_check <= 1'b0;
            no_response_error <= 1'b0;
            transfer_not_complete_error <= 1'b0;
        end

        IDLE: begin
            if(transaction_enable) begin
                state <= ADDR;
                ARVALID  <= 1'b1;
            end
            stop <= 1'b0;
            resp_error <= 1'b0;
            data_compare <= 1'b0;
            response_check <= 1'b0;
        end

        ADDR: begin
            if(ARREADY) begin
                state <= DATA;
                ARVALID  <= 1'b0;
                RREADY   <= 1'b1;
                ARADDR   <= ARADDR + burst_byte_length;
                burst_count <= ARLEN;
            end
            else begin
                RREADY   <= 1'b0;
            end
            resp_error <= 1'b0;
            data_compare <= 1'b0;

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
            if(RREADY && RVALID && id_match) begin
                read_data <= RDATA;
                data_compare <= 1'b1;
                burst_count <= burst_count - 1'd1;
                if(RRESP[1]) begin
                    resp_error <= 1'b1;
                end
                if(RLAST) begin
                    if(transfer_count == 32'd0) begin
                        state <= INIT;
                        stop <= 1'b1;
                    end
                    else begin
                        if(transaction_enable) begin
                            state <= ADDR;
                            ARVALID  <= 1'b1;
                        end
                        else begin
                            state <= IDLE;
                        end
                        transfer_count <= transfer_count - 32'd1;
                    end
                    RREADY   <= 1'b0;
                    if(burst_count != {LENWIDTH{1'b0}}) begin
                        burst_len_error <= 1'b1;
                    end
                end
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
                data_compare <= 1'b0;
                resp_error <= 1'b0;
            end
        end
        endcase
    end
end

wire adr_wen = ARREADY & ARVALID;

dgen #(.DATAWIDTH(DATAWIDTH))
i_dgen (
    .clk        (ACLK           ),
    .n_reset    (ARESETn        ),
    .wr         (adr_wen        ),
    .data_in    (ARADDR         ),
    .rd         (data_compare   ),
    .data_out   (expected_data  )
);

always @(posedge ACLK) begin
    if(!ARESETn) begin
        data_error <= 1'b0;
    end
    else begin
        if(start_req) begin
            data_error <= 1'b0;
        end
        else begin
            if(data_compare) begin
                data_error <= (expected_data != read_data);
            end
        end
    end
end

endmodule
