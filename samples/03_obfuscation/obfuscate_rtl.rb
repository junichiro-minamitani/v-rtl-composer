#!/usr/bin/env ruby
# Copyright (c) 2017-2026 Junichiro Minamitani
# Supported by Verification Technology Inc.
#
# Hierarchical RTL obfuscation sample using Obfuscation.
# Preserves top-level ports and parameters of FIFO3 while obfuscating
# internal signals, functions, generate blocks, instance names, and
# submodule names/ports/parameters across the hierarchy.

require "fileutils"
require "json"

# Load V-RTL Composer (prefers local repository checkout, falls back to installed gem)
local_lib = File.expand_path("../../lib/v_rtl_composer.rb", __dir__)
if File.exist?(local_lib)
  require local_lib
else
  require "v_rtl_composer"
end
include VRtlComposer

rtl_dir    = File.expand_path("../sample_data/RTL", __dir__)
output_dir = File.expand_path("output/obfuscate_rtl", __dir__)
FileUtils.mkdir_p(output_dir)

RtlFile.set_read_directory_path([rtl_dir])
RtlFile.set_write_directory(output_dir)

# Load top module and its submodules
RtlFile.read("FIFO.v")
RtlFile.read("FIFO3a.v")

# Configure and run hierarchical obfuscation
obf = Obfuscation.new("FIFO3")
obf.set_module_header("OBF_MOD_")

# Optional: exclude specific submodules (e.g., vendor primitives/macros) from obfuscation
# obf.set_dont_touch(["SOME_CELL"])

obf.execute

# Write obfuscated top module and all renamed submodules
RtlFile.write(VerilogModule.find("FIFO3"))
obf.newModuleNameList.compact.each do |mod_name|
  RtlFile.write(VerilogModule.find(mod_name))
end

# Save the rename mapping for internal reference / debugging
File.write(File.join(output_dir, "rename_map.json"), "#{JSON.pretty_generate(obf.renameMap)}\n")

# Verify structural connectivity of the obfuscated hierarchy
puts "=== Checking obfuscated hierarchy connectivity ==="
hier = HierarchicalOperation.new("FIFO3")
hier.check_design
