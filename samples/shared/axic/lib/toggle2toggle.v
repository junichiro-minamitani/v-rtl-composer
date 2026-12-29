// Copyright (c) 2017-2026 Junichiro Minamitani
// Supported by Verification Technology Inc.

module toggle2toggle (
    input       in_clk,
    input       in_reset_n,
    input       flag_in,
    output      prohibit_in,

    input       out_clk,
    input       out_reset_n,
    output      flag_out
);


//internal signal in_clk
reg     flag_in_1d_in;
reg     flag_out_1d_in;
reg     flag_out_2d_in;


//internal signal out_clk
reg     flag_in_1d_out;
reg     flag_in_2d_out;
reg     flag_out_1d_out;


//flag in_clk side
always @(posedge in_clk) begin
    if (!in_reset_n) begin
        flag_in_1d_in <= 1'b0;
    end
    else begin
        flag_in_1d_in <= flag_in;
    end
end


//flag out_clk side
always @(posedge out_clk) begin
    if (!out_reset_n) begin
        flag_in_1d_out <= 1'b0;
        flag_in_2d_out <= 1'b0;
    end
    else begin
        flag_in_1d_out <= flag_in_1d_in;
        flag_in_2d_out <= flag_in_1d_out;
    end
end

assign flag_out = flag_in_2d_out;


//prohibit out_clk side
always @(posedge out_clk) begin
    if (!out_reset_n) begin
        flag_out_1d_out <= 1'b0;
    end
    else begin
        flag_out_1d_out <= flag_in_2d_out;
    end
end


//prohibit in_clk side
always @(posedge in_clk) begin
    if (!in_reset_n) begin
        flag_out_1d_in <= 1'b0;
        flag_out_2d_in <= 1'b0;
    end
    else begin
        flag_out_1d_in <= flag_out_1d_out;
        flag_out_2d_in <= flag_out_1d_in;
    end
end

assign prohibit_in = flag_in ^ flag_out_2d_in;


endmodule
