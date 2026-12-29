# Copyright (c) 2017-2026 Junichiro Minamitani
# Supported by Verification Technology Inc.

$LOAD_PATH.unshift(File.expand_path("../lib", __dir__))

require "minitest/autorun"
require "tmpdir"
require "fileutils"
require "open3"
require "rbconfig"
require "v_rtl_composer"

module TestHelpers
  REPO_ROOT       = File.expand_path("..", __dir__)
  SAMPLE_RTL_DIR  = File.join(REPO_ROOT, "samples", "sample_data", "RTL")
  CLI_BIN         = File.join(REPO_ROOT, "bin", "v-rtl-check-connection")
  RUBY_BIN        = RbConfig.ruby

  def reset_vrtl_state
    VRtlComposer::VerilogModule.deleteAllModules
    VRtlComposer::RtlFile.set_write_format_verilog
    VRtlComposer::RtlFile.set_read_directory_path(["."])
    VRtlComposer::RtlFile.set_write_directory(".")
    VRtlComposer::VerilogSyntaxRule.treat_all_parameters_as_arguments(false)
  end

  def with_temp_dir
    Dir.mktmpdir("vrtl_test_") do |dir|
      yield dir
    end
  end

  def capture_quiet
    out, err = capture_io { yield }
    [out, err]
  end
end
