#!/usr/bin/env ruby
# Copyright (c) 2017-2026 Junichiro Minamitani
# Supported by Verification Technology Inc.
#
# Parse RTL and print module ports, internal variables, and instances.

local_lib = File.expand_path("../../lib/v_rtl_composer.rb", __dir__)
if File.exist?(local_lib)
  require local_lib
else
  require "v_rtl_composer"
end
include VRtlComposer

rtl_dir = File.expand_path("../sample_data/RTL", __dir__)
RtlFile.set_read_directory_path([rtl_dir])

# Load submodules in port-only mode and the top module in full
RtlFile.read("FIFO.v", :port_only)
RtlFile.read("FIFO3a.v")

top_module_name = "FIFO3"

if (top_module = VerilogModule.find(top_module_name))
  top_module.expandGenerateBlock

  puts "#{top_module.class.name.split('::').last}, #{top_module.name}, #{top_module.sourceFileName}, #{top_module.sourceLineNumber}"

  varlist = top_module.findVariableByName(/.*/)
  varlist.each do |var|
    if var.is_a?(ModulePort)
      puts "#{var.class.name.split('::').last}, #{var.name}, #{var.direction}, #{var.bitWidth}, #{var.sourceFileName}, #{var.sourceLineNumber}"
    elsif var.is_a?(VariableDeclaration)
      puts "#{var.class.name.split('::').last}, #{var.name}, #{var.bitWidth}, #{var.sourceFileName}, #{var.sourceLineNumber}"
    end
  end

  if (instlist = top_module.findInstanceByName(/.*/))
    instlist.each do |inst|
      puts "#{inst.class.name.split('::').last}, #{inst.name}, #{inst.moduleName}, #{inst.sourceFileName}, #{inst.sourceLineNumber}"
    end
  end
else
  puts "module #{top_module_name} is not found"
  exit 1
end
