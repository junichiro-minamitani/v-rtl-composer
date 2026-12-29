#!/usr/bin/env ruby
# Copyright (c) 2017-2026 Junichiro Minamitani
# Supported by Verification Technology Inc.
#
# Hierarchical net pull-up sample using HierarchicalThroughPort.

require "fileutils"

local_lib = File.expand_path("../../lib/v_rtl_composer.rb", __dir__)
if File.exist?(local_lib)
  require local_lib
else
  require "v_rtl_composer"
end
include VRtlComposer

rtl_dir    = File.expand_path("../sample_data/RTL", __dir__)
output_dir = File.expand_path("output/hierarchical_through_port", __dir__)
FileUtils.mkdir_p(output_dir)

RtlFile.set_read_directory_path([rtl_dir])
RtlFile.set_write_directory(output_dir)

# Output format for modified RTL (default is Verilog)
# RtlFile.set_write_format_verilog
# RtlFile.set_write_format_vhdl

# Load RTL modules
filelist = [
  "BUFWRAP.v",
  "ABTOP_pre.v",
  "FIFO.v",
  "FIFO3a.v",
  "AXIBUF0.v",
  "AXIBUF1.v",
  "AXIBUF2.v",
  "AXIBUF3.v",
  "AXIMBUF.v",
  "REG.v",
]
filelist.each { |file| RtlFile.read(file) }

# Target top module to pull lower-level nets up to
hier_port = HierarchicalThroughPort.new("ABTOP")

# Optional: set hierarchy separator (default is "/")
# HierarchicalInstance.setSeparator(".")

# Build hierarchy and uniquify multiply-instantiated modules along the target path
target_hierarchy = "axififo3/FIFO_UNIT_0_subfifo_first"
hier_port.build
hier_port.uniquify(target_hierarchy)

# Pull internal nets matching /ptr/ up through intermediate hierarchies to ABTOP
hier_port.generate_through_port(target_hierarchy, /ptr/)

# Write modified and uniquified modules
hier_port.write_update_module

# Run hierarchical connection check
hier_port.check_design
