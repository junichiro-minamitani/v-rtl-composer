# Copyright (c) 2017-2026 Junichiro Minamitani
# Supported by Verification Technology Inc.
#
# Step 2 DSL: 4-Master x 2-Slave AXI4 subsystem composition (DUTTOP).
# Wires four parameterized AXI4 bus masters and two AXI4 bus slaves to AXIC
# using Regexp-based bulk AXI4 port matching (axi_port(false)).

def dut_commands
  axi3 = false # AXI4 mode (8-bit AxLEN, no WID channel)

  master_ports = %w[master_port000 master_port001 master_port002 master_port003]
  slave_ports  = %w[slave_port000 slave_port001]

  master_ctrl_ports = %w[start_req transaction_enable stop transaction_error]
  slave_stat_ports  = %w[read_period write_period data_error]

  [
    ["DUTTOP",
      [Instance, "AXIC",          "axi_interconnect"],

      [Instance, "AxiBusMaster1", "master_port000"],
      [Instance, "AxiBusMaster1", "master_port001"],
      [Instance, "AxiBusMaster",  "master_port002"],
      [Instance, "AxiBusMaster",  "master_port003"],

      [Instance, "AxiBusSlave",   "slave_port000"],
      [Instance, "AxiBusSlave",   "slave_port001"],

      # Master 0 parameters
      [InstanceParameter, "master_port000", "MULTIPLE_ID",                      1],
      [InstanceParameter, "master_port000", "ID_BASE",                     "4'h0"],
      [InstanceParameter, "master_port000", "READ_TRANSACTION",                 1],
      [InstanceParameter, "master_port000", "READ_OUTSTANDING",                 8],
      [InstanceParameter, "master_port000", "READ_START_ADDRESS",  "32'h00000000"],
      [InstanceParameter, "master_port000", "READ_TRANSFER_LENGTH",           250],
      [InstanceParameter, "master_port000", "WRITE_TRANSACTION",                1],
      [InstanceParameter, "master_port000", "WRITE_OUTSTANDING",                8],
      [InstanceParameter, "master_port000", "WRITE_START_ADDRESS", "32'h00001000"],
      [InstanceParameter, "master_port000", "WRITE_TRANSFER_LENGTH",          270],
      [InstanceParameter, "master_port000", "CH_ADDR_OFFSET",      "32'h00001000"],
      [InstanceParameter, "master_port000", "MAX_BURST_LEN",               "8'd8"],
      [InstanceParameter, "master_port000", "MIN_BURST_LEN",               "8'd1"],

      # Master 1 parameters
      [InstanceParameter, "master_port001", "MULTIPLE_ID",                      1],
      [InstanceParameter, "master_port001", "ID_BASE",                     "4'h0"],
      [InstanceParameter, "master_port001", "READ_TRANSACTION",                 1],
      [InstanceParameter, "master_port001", "READ_OUTSTANDING",                 8],
      [InstanceParameter, "master_port001", "READ_START_ADDRESS",  "32'h00002000"],
      [InstanceParameter, "master_port001", "READ_TRANSFER_LENGTH",           200],
      [InstanceParameter, "master_port001", "WRITE_TRANSACTION",                1],
      [InstanceParameter, "master_port001", "WRITE_OUTSTANDING",                8],
      [InstanceParameter, "master_port001", "WRITE_START_ADDRESS", "32'h00802000"],
      [InstanceParameter, "master_port001", "WRITE_TRANSFER_LENGTH",          200],
      [InstanceParameter, "master_port001", "CH_ADDR_OFFSET",      "32'h00100000"],
      [InstanceParameter, "master_port001", "MAX_BURST_LEN",               "8'd8"],
      [InstanceParameter, "master_port001", "MIN_BURST_LEN",               "8'd8"],

      # Master 2 parameters
      [InstanceParameter, "master_port002", "MULTIPLE_ID",                      1],
      [InstanceParameter, "master_port002", "ID_BASE",                     "4'h0"],
      [InstanceParameter, "master_port002", "READ_TRANSACTION",                 1],
      [InstanceParameter, "master_port002", "READ_OUTSTANDING",                 8],
      [InstanceParameter, "master_port002", "READ_START_ADDRESS",  "32'h00004000"],
      [InstanceParameter, "master_port002", "READ_TRANSFER_LENGTH",            68],
      [InstanceParameter, "master_port002", "WRITE_TRANSACTION",                1],
      [InstanceParameter, "master_port002", "WRITE_OUTSTANDING",                8],
      [InstanceParameter, "master_port002", "WRITE_START_ADDRESS", "32'h00005000"],
      [InstanceParameter, "master_port002", "WRITE_TRANSFER_LENGTH",           59],
      [InstanceParameter, "master_port002", "CH_ADDR_OFFSET",      "32'h00001000"],
      [InstanceParameter, "master_port002", "MAX_BURST_LEN",               "8'd8"],
      [InstanceParameter, "master_port002", "MIN_BURST_LEN",               "8'd8"],

      # Master 3 parameters
      [InstanceParameter, "master_port003", "MULTIPLE_ID",                      1],
      [InstanceParameter, "master_port003", "ID_BASE",                     "4'h0"],
      [InstanceParameter, "master_port003", "READ_TRANSACTION",                 1],
      [InstanceParameter, "master_port003", "READ_OUTSTANDING",                 8],
      [InstanceParameter, "master_port003", "READ_START_ADDRESS",  "32'h00006000"],
      [InstanceParameter, "master_port003", "READ_TRANSFER_LENGTH",            70],
      [InstanceParameter, "master_port003", "WRITE_TRANSACTION",                1],
      [InstanceParameter, "master_port003", "WRITE_OUTSTANDING",                8],
      [InstanceParameter, "master_port003", "WRITE_START_ADDRESS", "32'h00007000"],
      [InstanceParameter, "master_port003", "WRITE_TRANSFER_LENGTH",           61],
      [InstanceParameter, "master_port003", "CH_ADDR_OFFSET",      "32'h00001000"],
      [InstanceParameter, "master_port003", "MAX_BURST_LEN",               "8'd4"],
      [InstanceParameter, "master_port003", "MIN_BURST_LEN",               "8'd4"],

      # Slave parameters
      [InstanceParameter, "slave_port000", "COUNTER_PERIOD",       "32'h00800000"],
      [InstanceParameter, "slave_port001", "COUNTER_PERIOD",       "32'h00800000"],

      # Bulk-wire all AXI4 master and slave channels to axi_interconnect using Regexp patterns
      *master_ports.map do |inst|
        [Connection,
          start_InstancePort(inst, axi_port(axi3)),
          generate_Net(change_name { |net| "#{inst}_#{net.name}" }),
          find_InstancePort("axi_interconnect")]
      end,
      *slave_ports.map do |inst|
        [Connection,
          start_InstancePort(inst, axi_port(axi3)),
          generate_Net(change_name { |net| "#{inst}_#{net.name}" }),
          find_InstancePort("axi_interconnect")]
      end,

      # Promote per-instance control and status ports to DUTTOP with instance-name prefixes
      # (prevents auto same-name connection from merging distinct instance outputs)
      *master_ports.map do |inst|
        [Connection,
          start_InstancePort(inst, master_ctrl_ports),
          generate_Net(change_name { |net| "#{inst}_#{net.name}" }),
          generate_ModulePort]
      end,
      *slave_ports.map do |inst|
        [Connection,
          start_InstancePort(inst, slave_stat_ports),
          generate_Net(change_name { |net| "#{inst}_#{net.name}" }),
          generate_ModulePort]
      end,
    ],
  ]
end
