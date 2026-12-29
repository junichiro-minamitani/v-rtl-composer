# Copyright (c) 2017-2026 Junichiro Minamitani
# Supported by Verification Technology Inc.

require_relative "test_helper"

class TestOperations < Minitest::Test
  include TestHelpers
  include VRtlComposer

  def setup
    reset_vrtl_state
  end

  def teardown
    reset_vrtl_state
  end

  def load_abtop_design(fifo3_file = "FIFO3.v")
    RtlFile.set_read_directory_path([SAMPLE_RTL_DIR])
    [
      "BUFWRAP.v",
      "ABTOP_pre.v",
      "FIFO.v",
      fifo3_file,
      "AXIBUF0.v",
      "AXIBUF1.v",
      "AXIBUF2.v",
      "AXIBUF3.v",
      "AXIMBUF.v",
      "REG.v",
    ].each { |f| RtlFile.read(f) }
  end

  def test_buffer_insertion
    with_temp_dir do |out_dir|
      load_abtop_design("FIFO3.v")
      RtlFile.set_write_directory(out_dir)

      buf = BufferInsertion.new("ABTOP")
      buf.set_buffer_cell("BUFWRAP")
      buf.set_buffer_cell_port_name("IN", "OUT")
      buf.set_buffer_cell_parameter_name("BITWIDTH")
      buf.insert_buffer_at_module_port(["clk", "reset"])
      buf.insert_buffer_at_instance_port("axififo0", [/^write/, /^read/])

      capture_quiet do
        buf.check_design
        buf.write_module
      end

      out_v = File.join(out_dir, "ABTOP.v")
      assert File.exist?(out_v)
      assert_includes File.read(out_v), "BUFWRAP"
    end
  end

  def test_module_refactoring_and_uniquification
    with_temp_dir do |out_dir|
      load_abtop_design("FIFO3.v")
      RtlFile.set_write_directory(out_dir)

      ref = ModuleRefactoring.new("ABTOP")
      instances = [
        "axififo2/FIFO_UNIT_0_subfifo_first",
        "axififo2/FIFO_UNIT_0_subfifo_second",
        "axififo2/FIFO_UNIT_0_subfifo_third",
      ]

      capture_quiet do
        ref.refactor(instances, "power_domain")
        ref.write_update_module
        ref.check_design
      end

      assert File.exist?(File.join(out_dir, "ABTOP.v"))
      assert File.exist?(File.join(out_dir, "ABTOP_power_domain.v"))
      assert File.exist?(File.join(out_dir, "FIFO3_copy1.v"))
    end
  end

  def test_hierarchical_through_port
    with_temp_dir do |out_dir|
      load_abtop_design("FIFO3a.v")
      RtlFile.set_write_directory(out_dir)

      htp = HierarchicalThroughPort.new("ABTOP")
      target = "axififo3/FIFO_UNIT_0_subfifo_first"

      ports = nil
      capture_quiet do
        htp.build
        htp.uniquify(target)
        ports = htp.generate_through_port(target, /ptr/)
        htp.write_update_module
        htp.check_design
      end

      assert_equal 2, ports.length
      assert File.exist?(File.join(out_dir, "ABTOP.v"))
      assert File.exist?(File.join(out_dir, "FIFO3_copy1.v"))
      assert File.exist?(File.join(out_dir, "FIFO_copy1.v"))
    end
  end

  def test_expand_generate_block
    with_temp_dir do |out_dir|
      RtlFile.set_read_directory_path([SAMPLE_RTL_DIR])
      RtlFile.set_write_directory(out_dir)
      RtlFile.read("FIFO.v")
      RtlFile.read("FIFO3dc.v")

      mod = VerilogModule.find("FIFO3")
      mod.setParameterValue("DATAWIDTH", 32)
      mod.expandGenerateBlock
      capture_quiet do
        mod.build
        mod.check_design
        RtlFile.write(mod)
      end

      out_v = File.join(out_dir, "FIFO3.v")
      assert File.exist?(out_v)
      content = File.read(out_v)
      assert_includes content, "FIFO_UNIT_3_subfifo_third"
    end
  end

  def test_hierarchical_obfuscation_preserves_top_interface
    with_temp_dir do |out_dir|
      RtlFile.set_read_directory_path([SAMPLE_RTL_DIR])
      RtlFile.set_write_directory(out_dir)
      RtlFile.read("FIFO.v")
      RtlFile.read("FIFO3a.v")

      obf = Obfuscation.new("FIFO3")
      obf.set_module_header("OBF_MOD_")
      capture_quiet { obf.execute }

      RtlFile.write(VerilogModule.find("FIFO3"))
      obf.newModuleNameList.compact.each do |name|
        RtlFile.write(VerilogModule.find(name))
      end

      top_v = File.read(File.join(out_dir, "FIFO3.v"))
      sub_v = File.read(File.join(out_dir, "OBF_MOD_1.v"))

      # Top-level ports and parameter must remain intact
      assert_includes top_v, "module FIFO3"
      assert_includes top_v, "DATAWIDTH"
      assert_includes top_v, "write_data"
      assert_includes top_v, "read_data"
      # Submodule must be obfuscated
      assert_includes sub_v, "module OBF_MOD_1"
      refute_includes sub_v, "wrptr"
      refute_includes sub_v, "rdptr"

      # Connectivity of obfuscated hierarchy must still be clean
      _out, err = capture_quiet do
        HierarchicalOperation.new("FIFO3").check_design
      end
      refute_includes err, "ERROR"
    end
  end
end
