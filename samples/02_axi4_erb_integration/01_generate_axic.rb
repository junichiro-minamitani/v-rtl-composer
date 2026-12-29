#!/usr/bin/env ruby
# Copyright (c) 2017-2026 Junichiro Minamitani
# Supported by Verification Technology Inc.
#
# Step 1: Generate parameterized AXI4 Interconnect (AXIC.v) from an ERB template
# using axic_config.rb and AxicRenderer, then verify its structural connectivity
# with V-RTL Composer.

require "fileutils"

# Load V-RTL Composer (prefers local repository checkout, falls back to installed gem)
local_lib = File.expand_path("../../lib/v_rtl_composer.rb", __dir__)
if File.exist?(local_lib)
  require local_lib
else
  require "v_rtl_composer"
end
include VRtlComposer

require_relative "../shared/axic/axic_renderer"
require_relative "axic_config"

axic_dir     = File.expand_path("../shared/axic", __dir__)
axic_lib_dir = File.join(axic_dir, "lib")
output_dir   = File.expand_path("output/01_generate_axic", __dir__)
FileUtils.mkdir_p(output_dir)

# 1. Generate AXIC.v (4-Master x 2-Slave AXI4 interconnect) via AxicRenderer
axic_rtl  = AxicRenderer.new(AXIC_CONFIG).render(File.join(axic_dir, "AXIC.v.erb"))
axic_path = File.join(output_dir, "AXIC.v")
File.write(axic_path, axic_rtl)
puts "Generated: #{axic_path}"

# 2. Load generated AXIC.v and supporting RTL primitives in V-RTL Composer
RtlFile.set_read_directory_path([output_dir, axic_lib_dir])
RtlFile.read(axic_path)
Dir.glob(File.join(axic_lib_dir, "*.v")).sort.each do |file_name|
  RtlFile.read(file_name, :port_only)
end

# 3. Run static connectivity check on the generated AXIC module
puts "=== Checking generated AXIC connectivity ==="
top_module = VerilogModule.find("AXIC")
top_module.build
top_module.check_design
