#!/usr/bin/env ruby
# Copyright (c) 2017-2026 Junichiro Minamitani
# Supported by Verification Technology Inc.
#
# Hierarchical refactoring sample using ModuleRefactoring.

require "fileutils"

local_lib = File.expand_path("../../lib/v_rtl_composer.rb", __dir__)
if File.exist?(local_lib)
  require local_lib
else
  require "v_rtl_composer"
end
include VRtlComposer

rtl_dir    = File.expand_path("../sample_data/RTL", __dir__)
output_dir = File.expand_path("output/rebuild_structure", __dir__)
FileUtils.mkdir_p(output_dir)

RtlFile.set_read_directory_path([rtl_dir])
RtlFile.set_write_directory(output_dir)

# Output format for generated RTL (default is Verilog)
# RtlFile.set_write_format_verilog
# RtlFile.set_write_format_vhdl

# Load RTL modules
filelist = [
  "ABTOP_pre.v",
  "FIFO.v",
  "FIFO3.v",
  "AXIBUF0.v",
  "AXIBUF1.v",
  "AXIBUF2.v",
  "AXIBUF3.v",
  "AXIMBUF.v",
  "REG.v",
]
filelist.each { |file| RtlFile.read(file) }

# Target top module for hierarchical refactoring
top_module = ModuleRefactoring.new("ABTOP")

# Enable backtrace output for debugging
# top_module.setPrintBackTrace

# Optional: set hierarchy separator (default is "/")
# HierarchicalInstance.setSeparator(".")

# ----------------------------------------------------------
# Name of the new submodule group to create directly under ABTOP
new_module_name = "power_domain"

# Hierarchical instance paths to aggregate into the new module
instance_list  = [
  "axififo2/FIFO_UNIT_0_subfifo_first",
  "axififo2/FIFO_UNIT_0_subfifo_second",
  "axififo2/FIFO_UNIT_0_subfifo_third",
]
instance_list += [
  "axififo2/FIFO_UNIT_1_subfifo_first",
  "axififo2/FIFO_UNIT_1_subfifo_second",
  "axififo2/FIFO_UNIT_1_subfifo_third",
]

# Uncomment to flatten the specified instances directly under the top module
# without creating a wrapper submodule:
# top_module.set_skip_generate_submodule

# Regroup the specified instances into ABTOP_power_domain
top_module.refactor(instance_list, new_module_name)

# ----------------------------------------------------------
# Write modified and newly created modules
top_module.write_update_module

# Run hierarchical connection check
top_module.check_design

# Export connectivity information to CSV
connect_info = ExtractConnectInfo.new("ABTOP")
connect_info.write_to_csv(File.join(output_dir, "connect_info.csv"))
