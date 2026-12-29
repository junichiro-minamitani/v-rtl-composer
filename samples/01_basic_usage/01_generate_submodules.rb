#!/usr/bin/env ruby
# Copyright (c) 2017-2026 Junichiro Minamitani
# Supported by Verification Technology Inc.
#
# Step 1: Generate submodule skeleton RTL files (A0..A3, AXIMBUF, REG)
# from shared AXI/APB bus specifications and submodules_spec.rb.

require "fileutils"

# Load V-RTL Composer (prefers local repository checkout, falls back to installed gem)
local_lib = File.expand_path("../../lib/v_rtl_composer.rb", __dir__)
if File.exist?(local_lib)
  require local_lib
else
  require "v_rtl_composer"
end
include VRtlComposer

# Load shared AXI/APB bus specifications and Step 1 submodule DSL
require_relative "../shared/bus_spec"
require_relative "submodules_spec"

output_dir = File.expand_path("output/01_generate_submodules", __dir__)
FileUtils.mkdir_p(output_dir)

RtlFile.set_write_directory(output_dir)

# Output format for newly generated RTL (default is Verilog)
# RtlFile.set_write_format_verilog
# RtlFile.set_write_format_vhdl

generator = ModuleGenerator.new

# Generate all submodule skeleton RTL files
submodule_commands.each { |command| generator.generate(command) }
