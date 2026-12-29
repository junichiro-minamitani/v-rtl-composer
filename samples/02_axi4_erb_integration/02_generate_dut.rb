#!/usr/bin/env ruby
# Copyright (c) 2017-2026 Junichiro Minamitani
# Supported by Verification Technology Inc.
#
# Step 2: Generate AXI4 Bus Master/Slave RTL from ERB templates, assemble
# the 4-Master x 2-Slave AXI4 subsystem (DUTTOP.v) using ModuleGenerator,
# run static connectivity checks, and export connectivity to CSV.

require "erb"
require "fileutils"

# Load V-RTL Composer (prefers local repository checkout, falls back to installed gem)
local_lib = File.expand_path("../../lib/v_rtl_composer.rb", __dir__)
if File.exist?(local_lib)
  require local_lib
else
  require "v_rtl_composer"
end
include VRtlComposer

# Load shared AXI3/AXI4 bus specifications, template config, and Step 2 DSL
require_relative "../shared/bus_spec"
require_relative "axic_config"
require_relative "dut_spec"

templates_dir  = File.expand_path("templates", __dir__)
submodules_dir = File.expand_path("submodules", __dir__)
axic_lib_dir   = File.expand_path("../shared/axic/lib", __dir__)
axic_out_dir   = File.expand_path("output/01_generate_axic", __dir__)
output_dir     = File.expand_path("output/02_generate_dut", __dir__)
FileUtils.mkdir_p(output_dir)

# Verify Step 1 generated AXIC.v before assembling DUTTOP
axic_path = File.join(axic_out_dir, "AXIC.v")
unless File.exist?(axic_path)
  STDERR.puts "Missing generated AXIC.v at #{axic_path}"
  STDERR.puts "Please run Step 1 first: ruby #{File.expand_path('01_generate_axic.rb', __dir__)}"
  exit 1
end

# 1. Generate AXI4 Bus Master and Slave RTL from ERB templates
master_erb = File.read(File.join(templates_dir, "AxiBusMaster.v.erb"))
File.write(
  File.join(output_dir, "AxiBusMaster.v"),
  ERB.new(master_erb, trim_mode: "<>").result_with_hash(module_name: "AxiBusMaster", num_of_masters: 8, axi3: false)
)
File.write(
  File.join(output_dir, "AxiBusMaster1.v"),
  ERB.new(master_erb, trim_mode: "<>").result_with_hash(module_name: "AxiBusMaster1", num_of_masters: 2, axi3: false)
)

slave_erb = File.read(File.join(templates_dir, "AxiBusSlave.v.erb"))
File.write(
  File.join(output_dir, "AxiBusSlave.v"),
  ERB.new(slave_erb, trim_mode: "<>").result_with_hash(AXI_SLAVE_CONFIG)
)

# 2. Configure RTL search paths and load module interfaces (:port_only mode)
RtlFile.set_read_directory_path([axic_out_dir, output_dir, submodules_dir, axic_lib_dir])
RtlFile.set_write_directory(output_dir)

%w[AXIC.v AxiBusMaster.v AxiBusMaster1.v AxiBusSlave.v].each do |file|
  RtlFile.read(file, :port_only)
end

# 3. Assemble DUTTOP, write DUTTOP.v, and run static connectivity checks
topgen = ModuleGenerator.new
dut_commands.each { |command| topgen.generate(command) }

# 4. Export DUTTOP port-to-port connectivity to CSV
connect_info = ExtractConnectInfo.new("DUTTOP")
connect_info.write_to_csv(File.join(output_dir, "connect_info.csv"))
