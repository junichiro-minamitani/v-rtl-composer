# Copyright (c) 2017-2026 Junichiro Minamitani
# Supported by Verification Technology Inc.

module VRtlComposer
  class ConnectionChecker
    include LogMessage

    attr_reader :top_module, :rtl_files, :port_only_files, :include_dirs, :hierarchical

    def initialize(
      top_module:,
      rtl_files: [],
      port_only_files: [],
      include_dirs: ["."],
      hierarchical: false,
      treat_all_parameters_as_arguments: true,
      verbose: true
    )
      @top_module = top_module
      @rtl_files = Array(rtl_files)
      @port_only_files = Array(port_only_files)
      @include_dirs = Array(include_dirs).dup
      @include_dirs << "." unless @include_dirs.include?(".")
      @hierarchical = hierarchical
      @treat_all_parameters_as_arguments = treat_all_parameters_as_arguments
      @verbose = verbose
    end

    def run
      RtlFile.set_read_directory_path(@include_dirs)
      if @treat_all_parameters_as_arguments
        VerilogSyntaxRule.treat_all_parameters_as_arguments
      end

      top_file_pattern = Regexp.new("\\A#{Regexp.escape(@top_module)}\\.s?v\\z")

      @rtl_files.each do |fname|
        if @hierarchical || top_file_pattern.match?(File.basename(fname))
          puts "Read: #{fname}" if @verbose
          RtlFile.read(fname)
        else
          puts "Read (port only): #{fname}" if @verbose
          RtlFile.read(fname, :port_only, :all_parameter)
        end
      end

      @port_only_files.each do |fname|
        puts "Read (port only): #{fname}" if @verbose
        RtlFile.read(fname, :port_only, :all_parameter)
      end

      puts "---------------------- Connection Check Result --------------------------" if @verbose

      if @hierarchical
        top_mod = HierarchicalOperation.new(@top_module)
        top_mod.set_all_instance_check
        top_mod.check_design
      else
        top_mod = VerilogModule.find(@top_module)
        raise VerilogImplementationError.new("Module not found: #{@top_module}") unless top_mod

        top_mod.build
        top_mod.check_design
      end
    end
  end
end
