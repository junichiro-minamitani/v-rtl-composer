# Copyright (c) 2017-2026 Junichiro Minamitani
# Supported by Verification Technology Inc.

require_relative "test_helper"

class TestNamespace < Minitest::Test
  include TestHelpers

  def test_require_does_not_pollute_global_namespace
    script = <<~RUBY
      require "fileutils"
      c0 = Object.constants
      m0 = Object.private_instance_methods + Object.instance_methods
      $LOAD_PATH.unshift(#{File.join(REPO_ROOT, "lib").inspect})
      require "v_rtl_composer"
      added_c = Object.constants - c0
      added_m = (Object.private_instance_methods + Object.instance_methods) - m0
      abort("Unexpected constants: \#{added_c.inspect}") unless added_c == [:VRtlComposer]
      abort("Unexpected methods: \#{added_m.inspect}") unless added_m.empty?
      puts VRtlComposer::VERSION
    RUBY

    stdout, stderr, status = Open3.capture3(RUBY_BIN, "-e", script)
    assert status.success?, "Subprocess failed: #{stderr}"
    assert_equal VRtlComposer::VERSION, stdout.strip
  end

  def test_explicit_namespace_and_dsl_module_methods
    br = VRtlComposer.BitRange(15, 0)
    assert_instance_of VRtlComposer::BitRangeDefinition, br

    expr = VRtlComposer.verilog_expression("a + b")
    assert_kind_of VRtlComposer::Expression, expr
  end

  def test_legacy_library_compat_shim_includes_vrtl_composer
    script = <<~RUBY
      $LOAD_PATH.unshift(#{File.join(REPO_ROOT, "lib").inspect})
      require "v_rtl_composer/library"
      abort("ModuleGenerator missing") unless defined?(ModuleGenerator)
      abort("RtlFile missing") unless defined?(RtlFile)
      abort("BitRange missing") unless BitRange(7, 0).is_a?(BitRangeDefinition)
      puts "OK"
    RUBY

    stdout, stderr, status = Open3.capture3(RUBY_BIN, "-e", script)
    assert status.success?, "Compat shim failed: #{stderr}"
    assert_equal "OK", stdout.strip
  end
end
