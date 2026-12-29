#!/usr/bin/env ruby
# Copyright (c) 2017-2026 Junichiro Minamitani
# Supported by Verification Technology Inc.
#
# LEGACY REFERENCE SAMPLE: Direct TopGenerator usage.
#
# NOTE: For new designs, prefer ModuleGenerator (see samples/01_basic_usage/),
# which invokes TopGenerator internally and automates multi-module integration.
# This script is kept for reference to demonstrate low-level TopGenerator features
# such as manual linking, OutputMux/InputDemux generation, and inline HDL merging.

require "fileutils"

local_lib = File.expand_path("../../../lib/v_rtl_composer.rb", __dir__)
if File.exist?(local_lib)
  require local_lib
else
  require "v_rtl_composer"
end
include VRtlComposer

require_relative "../../shared/bus_spec"

# ----------------------------------------------------------
# Configure RTL input/output directories
rtl_dir    = File.expand_path("../../sample_data/RTL", __dir__)
output_dir = File.expand_path("../output/top_module_generation", __dir__)
FileUtils.mkdir_p(output_dir)

RtlFile.set_read_directory_path([rtl_dir])
RtlFile.set_write_directory(output_dir)

# Output format for newly generated RTL (default is Verilog)
# RtlFile.set_write_format_verilog
# RtlFile.set_write_format_vhdl

# Load existing submodule RTL
filelist = [
  "FIFO5.v",
]
filelist.each { |file| RtlFile.read(file) }

test_port = [
  ["test_out", :output, BitRange(31, 0)],
  ["test_in",  :input,  BitRange(31, 0)],
]

# ----------------------------------------------------------
# Top-module composition commands (array-based DSL)

module_port_description = [
  [ModulePort, [
    [:input, "clk"],
    [:input, "reset"],
    [:input, "mode", BitRange(1, 0)],
  ]],

  # APB slave ports
  [ModulePort, APB(:slave, 16)],

  # AXI slave ports with channel prefixes
  [ModulePort, AXI(:slave, 32), change_name { |port| "S0_#{port.name}" }],
  [ModulePort, AXI(:slave, 32), change_name { |port| "S1_#{port.name}" }],
  [ModulePort, AXI(:slave, 32), change_name { |port| "S2_#{port.name}" }],
  [ModulePort, AXI(:slave, 32), change_name { |port| "S3_#{port.name}" }],

  # AXI master ports
  [ModulePort, AXI(:master), change_name { |port| "M_#{port.name}" }],

  # Test ports
  [ModulePort, test_port],

  # Module parameters (Integer or Verilog expression String)
  [Parameter, "DATAWIDTH", 32],
  [Parameter, "FIFODEPTH", 4],
]

instance_description = [
  # Submodule instances (missing module definitions are generated via generate_module)
  [Instance, "AXIBUF0", "axibuf0"],
  [Instance, "AXIBUF1", "axibuf1"],
  [Instance, "AXIBUF2", "axibuf2"],
  [Instance, "AXIBUF3", "axibuf3"],
  [Instance, "FIFO",    "axififo0"],
  [Instance, "FIFO",    "axififo1"],
  [Instance, "FIFO",    "axififo2"],
  [Instance, "FIFO",    "axififo3"],
  [Instance, "AXIMBUF", "aximbuf"],
  [Instance, "REG",     "apbreg"],
  [Instance, "TESTBLK", "test0"],

  # Instance parameter overrides
  [InstanceParameter, "axififo0", "DATAWIDTH", 32],
  [InstanceParameter, "axififo1", "DATAWIDTH", 32],
  [InstanceParameter, "axififo2", "DATAWIDTH", 32],
  [InstanceParameter, "axififo3", "DATAWIDTH", 32],
  [InstanceParameter, "axibuf0",  "DATAWIDTH", 32],
  [InstanceParameter, "axibuf1",  "DATAWIDTH", 32],
  [InstanceParameter, "axibuf2",  "DATAWIDTH", 32],
  [InstanceParameter, "axibuf3",  "DATAWIDTH", 32],

  # Instance port definitions
  [InstancePort, "aximbuf", AXI(:master, 64), change_name { |port| "M_#{port.name}" }],
]

connection_description = [
  # Connect module ports clk/reset to newly created ports on axibuf* and existing ports on axififo*
  [Connection, start_ModulePort(["clk", "reset"]), generate_Net, generate_InstancePort(/axibuf/)],
  [Connection, start_Net(["clk", "reset"]), find_InstancePort(/axififo/)],

  # Connect AXI slave and APB ports, stripping channel prefixes on axibuf*
  [Connection, start_ModulePort(/S0_.*/), generate_Net, generate_InstancePort("axibuf0", change_name { |net| net.name.sub(/^S\d_/, "") })],
  [Connection, start_ModulePort(/S1_.*/), generate_Net, generate_InstancePort("axibuf1", change_name { |net| net.name.sub(/^S\d_/, "") })],
  [Connection, start_ModulePort(/S2_.*/), generate_Net, generate_InstancePort("axibuf2", change_name { |net| net.name.sub(/^S\d_/, "") })],
  [Connection, start_ModulePort(/S3_.*/), generate_Net, generate_InstancePort("axibuf3", change_name { |net| net.name.sub(/^S\d_/, "") })],
  [Connection, start_ModulePort(/^P.*/),  generate_Net, generate_InstancePort("apbreg")],

  # Bulk-connect AXI master ports
  [Connection, start_InstancePort("aximbuf", axi_port), generate_Net, find_ModulePort],

  # Connect FIFO read/write interfaces and auto-generate opposite-direction instance ports
  [Connection, start_InstancePort("axififo0", [/^read.*/, "empty"]), generate_Net(change_name { |port| "S0_#{port.name}" }), generate_InstancePort("aximbuf", :opposite_direction)],
  [Connection, start_InstancePort("axififo1", [/^read.*/, "empty"]), generate_Net(change_name { |port| "S1_#{port.name}" }), generate_InstancePort("aximbuf", :opposite_direction)],
  [Connection, start_InstancePort("axififo2", [/^read.*/, "empty"]), generate_Net(change_name { |port| "S2_#{port.name}" }), generate_InstancePort("aximbuf", :opposite_direction)],
  [Connection, start_InstancePort("axififo3", [/^read.*/, "empty"]), generate_Net(change_name { |port| "S3_#{port.name}" }), generate_InstancePort("aximbuf", :opposite_direction)],

  [Connection, start_InstancePort("axififo0", [/^write.*/, "full"]), generate_Net(change_name { |port| "S0_#{port.name}" }), generate_InstancePort("axibuf0", :opposite_direction, change_name { |net| net.name.sub(/^S\d_/, "") })],
  [Connection, start_InstancePort("axififo1", [/^write.*/, "full"]), generate_Net(change_name { |port| "S1_#{port.name}" }), generate_InstancePort("axibuf1", :opposite_direction, change_name { |net| net.name.sub(/^S\d_/, "") })],
  [Connection, start_InstancePort("axififo2", [/^write.*/, "full"]), generate_Net(change_name { |port| "S2_#{port.name}" }), generate_InstancePort("axibuf2", :opposite_direction, change_name { |net| net.name.sub(/^S\d_/, "") })],
  [Connection, start_InstancePort("axififo3", [/^write.*/, "full"]), generate_Net(change_name { |port| "S3_#{port.name}" }), generate_InstancePort("axibuf3", :opposite_direction, change_name { |net| net.name.sub(/^S\d_/, "") })],

  # Additional instance ports
  [InstancePort, "axibuf0", [[:input, "mode", BitRange(1, 0)], [:output, "status", BitRange(3, 0)], [:input, "enable"]]],
  [InstancePort, "axibuf1", [[:input, "mode", BitRange(1, 0)], [:output, "status", BitRange(3, 0)], [:input, "enable"]]],
  [InstancePort, "axibuf2", [[:input, "mode", BitRange(1, 0)], [:output, "status", BitRange(3, 0)], [:input, "enable"]]],
  [InstancePort, "axibuf3", [[:input, "mode", BitRange(1, 0)], [:output, "status", BitRange(3, 0)], [:input, "enable"]]],

  [InstancePort, "apbreg", [
    [:output, "enable", BitRange(3, 0)],
    [:input,  "mode0"],
    [:input,  "mode1"],
  ]],

  # Tie off mode ports to constants
  [Connection, start_InstancePort("axibuf0", "mode"), set_Constant("2'b00")],
  [Connection, start_InstancePort("axibuf1", "mode"), set_Constant("2'b01")],
  [Connection, start_InstancePort("axibuf2", "mode"), set_Constant("2'b10")],
  [Connection, start_InstancePort("axibuf3", "mode"), set_Constant("2'b11")],

  # Bit-split nets across instances/ports using trailing index digits
  [Connection, start_InstancePort("apbreg", "enable"), generate_Net, find_InstancePort(/axibuf/, "enable", change_expression { |net, instance| m = instance.name.match(/axibuf(\d)$/); "#{net.name}[#{m[1]}]" })],
  [Connection, start_ModulePort("mode"), generate_Net, find_InstancePort("apbreg", /mode/, change_expression { |net, instance, port| m = port.name.match(/mode(\d)$/); "#{net.name}[#{m[1]}]" })],

  # Promote status ports to top-level module ports
  [Connection, start_InstancePort("axibuf0", "status"), generate_Net(change_name { |port| "S0_#{port.name}" }), generate_ModulePort],
  [Connection, start_InstancePort("axibuf1", "status"), generate_Net(change_name { |port| "S1_#{port.name}" }), generate_ModulePort],
  [Connection, start_InstancePort("axibuf2", "status"), generate_Net(change_name { |port| "S2_#{port.name}" }), generate_ModulePort],
  [Connection, start_InstancePort("axibuf3", "status"), generate_Net(change_name { |port| "S3_#{port.name}" }), generate_ModulePort],

  # Connect test circuit module
  [Connection, start_ModulePort("mode"),  find_Net,     generate_InstancePort("test0")],
  [Connection, start_ModulePort(/test/),  generate_Net, generate_InstancePort("test0")],
  [Connection, start_InstancePort("axififo0", /test/), generate_Net(change_name { |net| "afifo0_#{net.name}" }), generate_InstancePort("test0", :opposite_direction)],
  [Connection, start_InstancePort("axififo1", /test/), generate_Net(change_name { |net| "afifo1_#{net.name}" }), generate_InstancePort("test0", :opposite_direction)],
  [Connection, start_InstancePort("axififo2", /test/), generate_Net(change_name { |net| "afifo2_#{net.name}" }), generate_InstancePort("test0", :opposite_direction)],
  [Connection, start_InstancePort("axififo3", /test/), generate_Net(change_name { |net| "afifo3_#{net.name}" }), generate_InstancePort("test0", :opposite_direction)],
]

# ----------------------------------------------------------
# Top-module generation main

topgen = TopGenerator.new("ABTOP")
topgen.setPrintBackTrace

module_port_description.each { |line| topgen.generate(line) }
instance_description.each { |line| topgen.generate(line) }

# Finalize instance port bit widths after instance & parameter setup
topgen.link

connection_description.each { |line| topgen.generate(line) }

# Generate missing submodules, write RTL files, and check connectivity
topgen.generate_module
topgen.write_generated_module
topgen.check_design

# Export connectivity information to CSV
connect_info = ExtractConnectInfo.new(topgen.topModule)
connect_info.write_to_csv(File.join(output_dir, "connect_info.csv"))

# ----------------------------------------------------------
# Internal logic generation for TESTBLK (decoder + OutputMux / InputDemux)

test_circuit = TopGenerator.new("TESTBLK")
RtlFile.set_write_format_verilog

hdl = <<~VERILOG
  module dummy;
    reg [3:0] select;

    always @(*)
    begin
      case(mode)
      2'b00: select = 4'b0001;
      2'b01: select = 4'b0010;
      2'b10: select = 4'b0100;
      2'b11: select = 4'b1000;
      endcase
    end
  endmodule
VERILOG

test_circuit.topModule.add(read_verilog_string(hdl))

# One-hot select signals for mux/demux
enable_signal = ["select[0]", "select[1]", "select[2]", "select[3]"]

test_selector = [
  [OutputMux,  "test_out", enable_signal, ["afifo0_test_out", "afifo1_test_out", "afifo2_test_out", "afifo3_test_out"]],
  [InputDemux, "test_in",  enable_signal, ["afifo0_test_in",  "afifo1_test_in",  "afifo2_test_in",  "afifo3_test_in"]],
]

test_selector.each { |d| test_circuit.generate(d) }

test_circuit.write_generated_module
test_circuit.check_design
