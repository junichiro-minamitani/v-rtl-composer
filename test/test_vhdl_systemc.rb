# Copyright (c) 2017-2026 Junichiro Minamitani
# Supported by Verification Technology Inc.

require_relative "test_helper"

class TestVhdlAndSystemC < Minitest::Test
  include TestHelpers
  include VRtlComposer

  def setup
    reset_vrtl_state
  end

  def teardown
    reset_vrtl_state
  end

  def test_vhdl_read_and_write
    with_temp_dir do |out_dir|
      RtlFile.set_read_directory_path([SAMPLE_RTL_DIR])
      RtlFile.set_write_directory(out_dir)

      mod = RtlFile.read("TEST.vhd")
      refute_nil mod
      RtlFile.write(mod, "TEST_out.vhd")

      out_vhd = File.join(out_dir, "TEST_out.vhd")
      assert File.exist?(out_vhd)
      content = File.read(out_vhd)
      assert_match(/entity\s+test/i, content)
    end
  end

  def test_systemc_port_only_read
    RtlFile.set_read_directory_path([SAMPLE_RTL_DIR])
    mod = SystemCFile.read_port_only("TEST.h")
    refute_nil mod
    ports = mod.findPortByName(/.*/)
    refute_empty ports
    port_names = ports.map(&:name)
    assert_includes port_names, "clk"
    assert_includes port_names, "data_in"
  end
end
