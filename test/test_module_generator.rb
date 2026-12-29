# Copyright (c) 2017-2026 Junichiro Minamitani
# Supported by Verification Technology Inc.

require_relative "test_helper"

class TestModuleGenerator < Minitest::Test
  include TestHelpers
  include VRtlComposer

  def setup
    reset_vrtl_state
  end

  def teardown
    reset_vrtl_state
  end

  def test_module_generator_with_regexp_bit_split_tie_off_and_duplicate_port_guard
    with_temp_dir do |out_dir|
      RtlFile.set_read_directory_path([SAMPLE_RTL_DIR])
      RtlFile.set_write_directory(out_dir)
      RtlFile.read("FIFO.v", :port_only)
      RtlFile.read("REG.v", :port_only)

      commands = [
        [/.*/,
          [ModulePort, [
            [:input, "clk"],
            [:input, "reset"],
          ]],
        ],
        ["TEST_TOP",
          [ModulePort, [[:input, "must_open"]]],
          [Instance, "FIFO", "u_fifo0"],
          [Instance, "FIFO", "u_fifo1"],
          [Instance, "REG",  "u_reg"],
          [Connection, start_InstancePort("u_reg", "enable"), generate_Net,
                       find_InstancePort(/u_fifo/, "write",
                         change_expression { |net, inst| m = inst.name.match(/(\d)$/); "#{net.name}[#{m[1]}]" })],
          [Connection, start_InstancePort("u_reg", /mode/), set_all_bit(0)],
          [Connection, start_InstancePort(/u_fifo/, "full"), leave_open],
          [Connection, start_ModulePort("must_open"), leave_open],
        ],
      ]

      capture_quiet do
        gen = ModuleGenerator.new
        commands.each { |cmd| gen.generate(cmd) }
      end

      top_v = File.join(out_dir, "TEST_TOP.v")
      assert File.exist?(top_v), "Expected TEST_TOP.v to be generated"
      content = File.read(top_v)
      assert_includes content, "module TEST_TOP"
      assert_includes content, ".write(enable[0])"
      assert_includes content, ".write(enable[1])"
      assert_includes content, ".mode0(1'b0)"
      assert_includes content, ".mode1(1'b0)"
      assert_includes content, ".full()"

      csv_path = File.join(out_dir, "connect_info.csv")
      ExtractConnectInfo.new("TEST_TOP").write_to_csv(csv_path)
      assert File.exist?(csv_path)
      csv_text = File.read(csv_path)
      assert_includes csv_text, "u_reg,enable"
      assert_includes csv_text, "u_fifo0,write"
      assert_includes csv_text, "u_fifo1,write"
    end
  end

  def test_top_generator_mux_demux_and_inline_hdl_merge
    with_temp_dir do |out_dir|
      RtlFile.set_write_directory(out_dir)

      topgen = TopGenerator.new("MUX_TEST")
      topgen.generate([ModulePort, [
        [:input,  "mode"],
        [:input,  "in0",  BitRange(7, 0)],
        [:input,  "in1",  BitRange(7, 0)],
        [:output, "out0", BitRange(7, 0)],
        [:input,  "din",  BitRange(7, 0)],
        [:output, "d0",   BitRange(7, 0)],
        [:output, "d1",   BitRange(7, 0)],
      ]])

      hdl = <<~VERILOG
        module dummy;
          wire [1:0] sel;
          assign sel[0] = ~mode;
          assign sel[1] =  mode;
        endmodule
      VERILOG
      topgen.generate([Merge, hdl])
      topgen.generate([OutputMux,  "out0", ["sel[0]", "sel[1]"], ["in0", "in1"]])
      topgen.generate([InputDemux, "din",  ["sel[0]", "sel[1]"], ["d0",  "d1"]])

      capture_quiet do
        topgen.write_generated_module
        topgen.check_design
      end

      mux_v = File.join(out_dir, "MUX_TEST.v")
      assert File.exist?(mux_v)
      content = File.read(mux_v)
      assert_includes content, "assign out0 ="
      assert_includes content, "assign d0 ="
      assert_includes content, "assign d1 ="
    end
  end
end
