module REG (
                input				PCLK,
                input				PRESETn,
                input			[15:0]	PADDR,
                input				PENABLE,
                input				PWRITE,
                input			[31:0]	PWDATA,
                output				PREADY,
                output			[31:0]	PRDATA,
                output				PSLVERR,
                input				PSEL,
                output			[3:0]	enable,
                input				mode0,
                input				mode1
    );
endmodule
