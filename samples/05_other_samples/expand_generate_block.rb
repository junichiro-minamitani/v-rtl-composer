#!/usr/bin/env ruby
# Copyright (c) 2017-2026 Junichiro Minamitani
# Supported by Verification Technology Inc.
#
# Generate block expansion sample.

require "fileutils"

local_lib = File.expand_path("../../lib/v_rtl_composer.rb", __dir__)
if File.exist?(local_lib)
  require local_lib
else
  require "v_rtl_composer"
end
include VRtlComposer

rtl_dir    = File.expand_path("../sample_data/RTL", __dir__)
output_dir = File.expand_path("output/expand_generate_block", __dir__)
FileUtils.mkdir_p(output_dir)

RtlFile.set_read_directory_path([rtl_dir])
RtlFile.set_write_directory(output_dir)

# Load RTL modules
RtlFile.read("FIFO.v")
RtlFile.read("FIFO3dc.v")

# Look up target module and expand generate blocks
if (top_module = VerilogModule.find("FIFO3"))
  # Temporarily override parameter value (does not rewrite the parameter declaration)
  top_module.setParameterValue("DATAWIDTH", 32)

  # Expand generate blocks using the overridden parameter value
  top_module.expandGenerateBlock

  # Check connectivity under the overridden parameter value
  top_module.build
  top_module.check_design

  # Write expanded RTL to file
  RtlFile.write(top_module)
end
