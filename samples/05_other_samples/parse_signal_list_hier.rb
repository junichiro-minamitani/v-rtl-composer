#!/usr/bin/env ruby
# Copyright (c) 2017-2026 Junichiro Minamitani
# Supported by Verification Technology Inc.
#
# Parse RTL hierarchy and export ports, signals, instances, and cross-references as JSON.

require "fileutils"
require "json"

local_lib = File.expand_path("../../lib/v_rtl_composer.rb", __dir__)
if File.exist?(local_lib)
  require local_lib
else
  require "v_rtl_composer"
end
include VRtlComposer

@module_list = []

def all_obj(top_module, module_list)
  {
    "top_module"  => top_module,
    "module_list" => module_list,
  }
end

def module_obj(vmod, hier, parameter, port, signal, instance, cross_reference)
  {
    "module_name"            => vmod.name,
    "file_name"              => vmod.sourceFileName,
    "line_number"            => vmod.sourceLineNumber,
    "hierarchy"              => hier,
    "parameter"              => parameter,
    "port"                   => port,
    "signal"                 => signal,
    "instance"               => instance,
    "signal_cross_reference" => cross_reference,
  }
end

def parameter_obj(param_list)
  result = {}
  param_list.each { |param| result[param.name] = param.value }
  result
end

def variable_obj(var)
  {
    "type"        => var.class.name.split("::").last,
    "name"        => var.name,
    "bit_width"   => var.bitWidth,
    "file_name"   => var.sourceFileName,
    "line_number" => var.sourceLineNumber,
  }
end

def signal_obj(signal)
  result = variable_obj(signal)
  result["bit_range"] = signal.bitRange
  result
end

def port_obj(port)
  result = signal_obj(port)
  result["direction"] = port.direction
  result
end

def cross_ref_obj(name, decl, reference_lines)
  {
    "name"             => name,
    "declaration_line" => decl.sourceLineNumber,
    "reference_line"   => reference_lines,
  }
end

def instance_obj(inst)
  {
    "name"        => inst.name,
    "module_name" => inst.moduleName,
    "file_name"   => inst.sourceFileName,
    "line_number" => inst.sourceLineNumber,
  }
end

# Recursively analyze ports, signals, cross-references, and submodule instances
def analysis_signals(vmod, hier, param_redef_list)
  param_redef_list.each do |para|
    vmod.add(para)
  end
  parameter_hash = parameter_obj(param_redef_list)

  vmod.build
  vmod.connect

  port_list = []
  signal_list = []

  varlist = vmod.findVariableByName(/.*/)
  varlist.each do |var|
    if var.is_a?(ModulePort)
      var.bitRange.toConstant(vmod.evalEnv) if var.bitRange
      port_list.push(port_obj(var))
    elsif var.is_a?(Reg)
      var.bitRange.toConstant(vmod.evalEnv) if var.bitRange
      signal_list.push(signal_obj(var))
    elsif var.is_a?(VariableDeclaration)
      signal_list.push(variable_obj(var))
    end
  end

  cross_reference_list = []
  if (connection_list = vmod.findConnectionByName(/.*/))
    connection_list.each do |connection|
      name = connection.name
      decl = connection.declaration
      reference_lines = []
      if (clist = connection.connectList)
        clist.each do |node|
          next unless node

          reference_lines.push(node.sourceLineNumber)
          puts node.class.name unless node.sourceLineNumber
        end
      end
      cross_reference_list.push(cross_ref_obj(name, decl, reference_lines))
    end
  end

  instance_list = []
  if (instlist = vmod.findInstanceByName(/.*/))
    instlist.each { |inst| instance_list.push(instance_obj(inst)) }
  end

  @module_list.push(module_obj(vmod, hier, parameter_hash, port_list, signal_list, instance_list, cross_reference_list))

  if instlist
    instlist.each do |inst|
      unless (submod = VerilogModule.find(inst.moduleName))
        RtlFile.read(inst.moduleName)
        submod = VerilogModule.find(inst.moduleName)
      end
      next_hier = hier ? "#{hier}/#{inst.name}" : inst.name
      analysis_signals(submod, next_hier, inst.parameterArgumentList)
    end
  end
end

# ----------------------------------------------------------
# Main
# ----------------------------------------------------------

config_path =
  if ARGV.empty?
    File.expand_path("parse_parameter.json", __dir__)
  elsif ARGV.length == 1
    File.expand_path(ARGV[0])
  else
    STDERR.puts "Usage: ruby #{$PROGRAM_NAME} [parse_parameter.json]"
    exit 1
  end

config_dir = File.dirname(config_path)
argument = JSON.parse(File.read(config_path))

dirlist = argument["RTL_dir_list"]
if dirlist.is_a?(Array)
  resolved_dirs = dirlist.map { |d| File.expand_path(d, config_dir) }
  RtlFile.set_read_directory_path(resolved_dirs)
end

file_list = argument["read_file_list"]
if file_list.is_a?(Array)
  file_list.each { |filename| RtlFile.read(filename) }
end

top_module_name = argument["top_module"]

paralist = argument["parameter"]
parameter_redefinition = []
if paralist.is_a?(Hash)
  paralist.each do |name, value|
    if value.is_a?(Integer)
      parameter_redefinition.push(ParameterArgument.new(name, value))
    elsif value.is_a?(String)
      parameter_redefinition.push(ParameterArgument.new(name, verilog_expression(value).eval))
    else
      puts "parameter error in JSON: #{name}, #{value}"
    end
  end
end

parse_output_file = argument["parse_output_json_file"]
parse_output_file = File.expand_path(parse_output_file, config_dir) if parse_output_file

if (top_module = VerilogModule.find(top_module_name))
  analysis_signals(top_module, nil, parameter_redefinition)
else
  puts "module #{top_module_name} is not found"
  exit 1
end

json_str = JSON.pretty_generate(all_obj(top_module_name, @module_list))
if parse_output_file
  FileUtils.mkdir_p(File.dirname(parse_output_file))
  File.write(parse_output_file, "#{json_str}\n")
else
  puts json_str
end
