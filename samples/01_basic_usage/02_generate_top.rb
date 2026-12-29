#!/usr/bin/env ruby
# Copyright (c) 2017-2026 Junichiro Minamitani
# Supported by Verification Technology Inc.
#
# Step 2: Load existing/generated submodules, assemble top module ATOP,
# run static connectivity checks, and export connectivity CSV.

require "fileutils"

# Load V-RTL Composer (prefers local repository checkout, falls back to installed gem)
local_lib = File.expand_path("../../lib/v_rtl_composer.rb", __dir__)
if File.exist?(local_lib)
  require local_lib
else
  require "v_rtl_composer"
end
include VRtlComposer

# Load shared AXI/APB bus specifications and Step 2 top-level DSL
require_relative "../shared/bus_spec"
require_relative "top_spec"

rtl_dir        = File.expand_path("../sample_data/RTL", __dir__)
submodules_dir = File.expand_path("output/01_generate_submodules", __dir__)
output_dir     = File.expand_path("output/02_generate_top", __dir__)
FileUtils.mkdir_p(output_dir)

# Verify Step 1 outputs exist before assembling ATOP
generated_submodules = %w[A0.v A1.v A2.v A3.v AXIMBUF.v REG.v]
missing = generated_submodules.reject { |f| File.exist?(File.join(submodules_dir, f)) }
unless missing.empty?
  STDERR.puts "Missing generated submodule RTL: #{missing.join(', ')}"
  STDERR.puts "Please run Step 1 first: ruby #{File.expand_path('01_generate_submodules.rb', __dir__)}"
  exit 1
end

# Configure RTL search paths (generated submodules + existing RTL) and output directory
RtlFile.set_read_directory_path([submodules_dir, rtl_dir])
RtlFile.set_write_directory(output_dir)

# Load submodule port interfaces (:port_only avoids parsing internal behavioral logic)
generated_submodules.each { |file| RtlFile.read(file, :port_only) }
RtlFile.read("FIFO.v", :port_only)

# Assemble top module ATOP, write ATOP.v, and check connectivity
topgen = ModuleGenerator.new

# Enable backtrace output for debugging
# topgen.setPrintBackTrace

# Disable automatic connection of unconnected instance ports with the same name
# topgen.set_skip_auto_instance_port_connection

# Disable automatic promotion of unconnected instance ports to top-level module ports
# topgen.set_skip_auto_module_port_generation

top_commands.each { |command| topgen.generate(command) }

# Export top-level connectivity information to CSV
connect_info = ExtractConnectInfo.new("ATOP")
connect_info.write_to_csv(File.join(output_dir, "connect_info.csv"))
