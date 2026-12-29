#!/usr/bin/env ruby
# Copyright (c) 2017-2026 Junichiro Minamitani
# Supported by Verification Technology Inc.
#
# Buffer insertion sample using BufferInsertion.

require "fileutils"

local_lib = File.expand_path("../../lib/v_rtl_composer.rb", __dir__)
if File.exist?(local_lib)
  require local_lib
else
  require "v_rtl_composer"
end
include VRtlComposer

rtl_dir    = File.expand_path("../sample_data/RTL", __dir__)
output_dir = File.expand_path("output/buffer_insertion", __dir__)
FileUtils.mkdir_p(output_dir)

RtlFile.set_read_directory_path([rtl_dir])
RtlFile.set_write_directory(output_dir)

# Load target top module, buffer cell, and submodules
filelist = [
  "BUFWRAP.v",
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

# Target module for buffer insertion
buf_ins = BufferInsertion.new("ABTOP")

# Configure buffer cell module name, port names, and bit-width parameter name
buf_ins.set_buffer_cell("BUFWRAP")
buf_ins.set_buffer_cell_port_name("IN", "OUT")
buf_ins.set_buffer_cell_parameter_name("BITWIDTH")

# Optional: customize buffer instance name (default: "<buffer>_<6-digit-num>")
# buf_ins.set_instance_name_generator { |net, num| "%s_buf_%04d" % [net.name, num] }

# Optional: customize inserted net name (default: "<net>_buf")
# buf_ins.set_net_name_generator { |net| "#{net.name}_buf_replaced" }

# Insert buffers at module ports (Regexp, String, or Array)
# buf_ins.insert_buffer_at_module_port(/.*/)
buf_ins.insert_buffer_at_module_port(["clk", "reset"])

# Insert buffers at instance ports (instance name and port name: Regexp, String, or Array)
buf_ins.insert_buffer_at_instance_port("axififo0", [/^write/, /^read/])

# Verify connectivity after buffer insertion
buf_ins.check_design

# Write the modified module
buf_ins.write_module
