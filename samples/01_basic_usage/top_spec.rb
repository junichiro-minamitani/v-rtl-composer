# Copyright (c) 2017-2026 Junichiro Minamitani
# Supported by Verification Technology Inc.
#
# Step 2 DSL: Top-level module (ATOP) instantiation and interconnection rules.
# Used by 02_generate_top.rb after loading existing/generated submodules.

def top_commands
  fifo_write_signals = %w[write_data full write]
  fifo_read_signals  = %w[read_data empty read]

  # Composition rules for top module ATOP:
  # - Instance ports and module ports with matching names are connected automatically.
  # - Unconnected instance ports are automatically promoted to module ports.
  [
    ["ATOP",
      [ModulePort, [
        [:input,  "clk"],
        [:input,  "reset"],
        [:input,  "mode", BitRange(1, 0)],
        [:input,  "must_open1"],
        [:output, "must_open2"],
      ]],
      [ModulePort, AXI(:master, 32)],

      [Instance, "A0",      "axibuf0"],
      [Instance, "A1",      "axibuf1"],
      [Instance, "A2",      "axibuf2"],
      [Instance, "A3",      "axibuf3"],
      [Instance, "FIFO",    "axififo0"],
      [Instance, "FIFO",    "axififo1"],
      [Instance, "FIFO",    "axififo2"],
      [Instance, "FIFO",    "axififo3"],
      [Instance, "AXIMBUF", "aximbuf"],
      [Instance, "REG",     "apbreg"],

      # Connect FIFO instances to AXI buffers with renamed nets
      [Connection, start_InstancePort("axififo0", fifo_write_signals), generate_Net(change_name { |net| "C0_#{net.name}" }), find_InstancePort("axibuf0")],
      [Connection, start_InstancePort("axififo1", fifo_write_signals), generate_Net(change_name { |net| "C1_#{net.name}" }), find_InstancePort("axibuf1")],
      [Connection, start_InstancePort("axififo2", fifo_write_signals), generate_Net(change_name { |net| "C2_#{net.name}" }), find_InstancePort("axibuf2")],
      [Connection, start_InstancePort("axififo3", fifo_write_signals), generate_Net(change_name { |net| "C3_#{net.name}" }), find_InstancePort("axibuf3")],
      [Connection, start_InstancePort("axififo0", fifo_read_signals),  generate_Net(change_name { |net| "C0_#{net.name}" }), find_InstancePort("aximbuf")],
      [Connection, start_InstancePort("axififo1", fifo_read_signals),  generate_Net(change_name { |net| "C1_#{net.name}" }), find_InstancePort("aximbuf")],
      [Connection, start_InstancePort("axififo2", fifo_read_signals),  generate_Net(change_name { |net| "C2_#{net.name}" }), find_InstancePort("aximbuf")],
      [Connection, start_InstancePort("axififo3", fifo_read_signals),  generate_Net(change_name { |net| "C3_#{net.name}" }), find_InstancePort("aximbuf")],

      # Bulk-connect AXI master ports while stripping the "M_" prefix
      [Connection, start_InstancePort("aximbuf", axi_port), generate_Net(change_name { |net| net.name.sub(/^M_/, "") }), find_ModulePort],

      # Bit-split a bus net across instances based on the trailing instance index
      [Connection, start_InstancePort("apbreg", "enable"), generate_Net, find_InstancePort(/axibuf/, "enable", change_expression { |net, instance| m = instance.name.match(/axibuf(\d)$/); "#{net.name}[#{m[1]}]" })],

      # Explicitly leave specified instance/module ports open (suppresses open-port warnings)
      [Connection, start_InstancePort(/axibuf\d/, /status/), leave_open],
      [Connection, start_ModulePort(/must_open/),            leave_open],

      # Tie off unused control inputs to constant 0
      [Connection, start_InstancePort(/axibuf\d/, /ctrl/),   set_all_bit(0)],
    ],
  ]
end
