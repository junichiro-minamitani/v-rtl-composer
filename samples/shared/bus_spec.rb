# Copyright (c) 2017-2026 Junichiro Minamitani
# Supported by Verification Technology Inc.
#
# Shared AXI (AXI3 / AXI4) and APB bus specifications and port search patterns
# for V-RTL Composer samples.

# AXI clock and reset ports
def AXI_clock
  [
    [:input, "ACLK"],
    [:input, "ARESETn"],
  ]
end

# AXI bus port specification (supports both AXI3 and AXI4)
#
# Examples:
#   AXI(:master, 64, 8)                  # AXI3 (default, 4-bit AxLEN, includes WID)
#   AXI(:slave, 32, 4, axi3: false)      # AXI4 (8-bit AxLEN, omits WID, includes RRESP)
def AXI(mode = :master, data_width = 64, id_width = 8, addr_width: 32, axi3: true)
  if mode == :master
    master = :output
    slave  = :input
  else
    master = :input
    slave  = :output
  end

  len_msb = axi3 ? 3 : 7

  spec = [
    [master, "AWID",    BitRange(id_width - 1, 0)       ],
    [master, "AWADDR",  BitRange(addr_width - 1, 0)     ],
    [master, "AWLEN",   BitRange(len_msb, 0)            ],
    [master, "AWSIZE",  BitRange(2, 0)                  ],
    [master, "AWBURST", BitRange(1, 0)                  ],
    [master, "AWLOCK",  BitRange(1, 0)                  ],
    [master, "AWCACHE", BitRange(3, 0)                  ],
    [master, "AWPROT",  BitRange(2, 0)                  ],
    [master, "AWVALID"                                  ],
    [slave,  "AWREADY"                                  ],
    [master, "WDATA",   BitRange(data_width - 1, 0)     ],
    [master, "WSTRB",   BitRange(data_width / 8 - 1, 0) ],
    [master, "WLAST"                                    ],
    [master, "WVALID"                                   ],
    [slave,  "WREADY"                                   ],
    [slave,  "BID",     BitRange(id_width - 1, 0)       ],
    [slave,  "BRESP",   BitRange(1, 0)                  ],
    [slave,  "BVALID"                                   ],
    [master, "BREADY"                                   ],

    [master, "ARID",    BitRange(id_width - 1, 0)       ],
    [master, "ARADDR",  BitRange(addr_width - 1, 0)     ],
    [master, "ARLEN",   BitRange(len_msb, 0)            ],
    [master, "ARSIZE",  BitRange(2, 0)                  ],
    [master, "ARBURST", BitRange(1, 0)                  ],
    [master, "ARLOCK",  BitRange(1, 0)                  ],
    [master, "ARCACHE", BitRange(3, 0)                  ],
    [master, "ARPROT",  BitRange(2, 0)                  ],
    [master, "ARVALID"                                  ],
    [slave,  "ARREADY"                                  ],
    [slave,  "RID",     BitRange(id_width - 1, 0)       ],
    [slave,  "RRESP",   BitRange(1, 0)                  ],
    [slave,  "RDATA",   BitRange(data_width - 1, 0)     ],
    [slave,  "RLAST"                                    ],
    [slave,  "RVALID"                                   ],
    [master, "RREADY"                                   ],
  ]

  spec.push([master, "WID", BitRange(id_width - 1, 0)]) if axi3

  spec
end

# AXI bus port search patterns (array of Regexp)
AxiPort = [
  /A?[WBR]ID/,
  /A?[WBR]VALID/,
  /A?[WBR]READY/,

  /A[WR]ADDR/,
  /A[WR]LEN/,
  /A[WR]SIZE/,
  /A[WR]BURST/,
  /A[WR]LOCK/,
  /A[WR]CACHE/,
  /A[WR]PROT/,

  /[WR]DATA/,
  /[WR]LAST/,
  /WSTRB/,
  /[BR]RESP/,
]

# AXI bus port search patterns (supports AXI3/AXI4 and optional pattern block)
#
# Examples:
#   axi_port()                       # AXI3 patterns (includes WID)
#   axi_port(false)                  # AXI4 patterns (excludes WID)
#   axi_port(false) { |s| "S0_#{s}" } # AXI4 patterns prefixed with "S0_"
def axi_port(axi3 = true, &change_pattern)
  find_pattern = [
    "A?RID",
    "BID",
    "A?[WBR]VALID",
    "A?[WBR]READY",

    "A[WR]ADDR",
    "A[WR]LEN",
    "A[WR]SIZE",
    "A[WR]BURST",
    "A[WR]LOCK",
    "A[WR]CACHE",
    "A[WR]PROT",

    "[WR]DATA",
    "[WR]LAST",
    "WSTRB",
    "[BR]RESP",
  ]

  if axi3
    find_pattern.unshift("A?WID")
  else
    find_pattern.push("AWID")
  end

  if change_pattern.is_a?(Proc)
    find_pattern.map { |str| Regexp.new(change_pattern.call(str)) }
  else
    find_pattern.map { |str| Regexp.new(str) }
  end
end

# APB bus port specification
def APB(mode = :slave, addr_width = 32, data_width = 32)
  if mode == :slave
    master = :input
    slave  = :output
  else
    master = :output
    slave  = :input
  end

  apb_spec = [
    [:input, "PCLK"                           ],
    [:input, "PRESETn"                        ],
    [master, "PADDR",  BitRange(addr_width - 1, 0)],
    [master, "PENABLE"                        ],
    [master, "PWRITE"                         ],
    [master, "PWDATA", BitRange(data_width - 1, 0)],
    [slave,  "PREADY"                         ],
    [slave,  "PRDATA", BitRange(data_width - 1, 0)],
    [slave,  "PSLVERR"                        ],
  ]

  apb_spec.push([:input, "PSEL"]) if mode == :slave

  apb_spec
end
