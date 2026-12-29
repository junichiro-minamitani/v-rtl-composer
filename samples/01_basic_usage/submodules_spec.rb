# Copyright (c) 2017-2026 Junichiro Minamitani
# Supported by Verification Technology Inc.
#
# Step 1 DSL: Submodule port interface specifications.
# Used by 01_generate_submodules.rb to generate skeleton RTL files
# (A0.v, A1.v, A2.v, A3.v, AXIMBUF.v, REG.v).

def submodule_commands
  # Internal FIFO interface port definitions
  fifo_write_port = [
    [:output, "write_data", BitRange(15, 0)],
    [:input,  "full"],
    [:output, "write"],
  ]
  fifo_read_port = [
    [:input,  "read_data", BitRange(15, 0)],
    [:input,  "empty"],
    [:output, "read"],
  ]

  [
    # Common ports applied to every module matching the Regexp
    [/.*/,
      [ModulePort, [
        [:input, "clk"],
        [:input, "reset"],
        [:input, "mode", BitRange(1, 0)],
      ]],
    ],

    # Generate module A0
    ["A0",
      [ModulePort, AXI(:slave, 32), change_name { |port| "C0_#{port.name}" }],
      [ModulePort, fifo_write_port, change_name { |port| "C0_#{port.name}" }],
      [ModulePort, [
        [:input,  "ctrl0",  BitRange(1, 0)],
        [:output, "status", BitRange(3, 0)],
        [:input,  "enable"],
      ]],
    ],

    # Generate module A1
    ["A1",
      [ModulePort, AXI(:slave, 32), change_name { |port| "C1_#{port.name}" }],
      [ModulePort, fifo_write_port, change_name { |port| "C1_#{port.name}" }],
      [ModulePort, [
        [:input,  "ctrl1",  BitRange(2, 0)],
        [:output, "status", BitRange(3, 0)],
        [:input,  "enable"],
      ]],
    ],

    # Generate module A2
    ["A2",
      [ModulePort, AXI(:slave, 32), change_name { |port| "C2_#{port.name}" }],
      [ModulePort, fifo_write_port, change_name { |port| "C2_#{port.name}" }],
      [ModulePort, [
        [:input,  "ctrl2",  BitRange(3, 0)],
        [:output, "status", BitRange(3, 0)],
        [:input,  "enable"],
      ]],
    ],

    # Generate module A3
    ["A3",
      [ModulePort, AXI(:slave, 32), change_name { |port| "C3_#{port.name}" }],
      [ModulePort, fifo_write_port, change_name { |port| "C3_#{port.name}" }],
      [ModulePort, [
        [:input,  "ctrl3",  BitRange(4, 0)],
        [:output, "status", BitRange(3, 0)],
        [:input,  "enable"],
      ]],
    ],

    # Generate module AXIMBUF
    ["AXIMBUF",
      [ModulePort, AXI(:master, 32), change_name { |port| "M_#{port.name}" }],
      [ModulePort, fifo_read_port,   change_name { |port| "C0_#{port.name}" }],
      [ModulePort, fifo_read_port,   change_name { |port| "C1_#{port.name}" }],
      [ModulePort, fifo_read_port,   change_name { |port| "C2_#{port.name}" }],
      [ModulePort, fifo_read_port,   change_name { |port| "C3_#{port.name}" }],
    ],

    # Generate module REG
    ["REG",
      [ModulePort, APB(:slave, 16)],
      [ModulePort, [[:output, "enable", BitRange(3, 0)]]],
    ],
  ]
end
