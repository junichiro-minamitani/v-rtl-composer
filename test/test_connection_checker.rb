# Copyright (c) 2017-2026 Junichiro Minamitani
# Supported by Verification Technology Inc.

require_relative "test_helper"

class TestConnectionChecker < Minitest::Test
  include TestHelpers
  include VRtlComposer

  def setup
    reset_vrtl_state
  end

  def teardown
    reset_vrtl_state
  end

  def test_filelist_parser_directives_and_env_expansion
    with_temp_dir do |dir|
      sub_f = File.join(dir, "sub.f")
      main_f = File.join(dir, "main.f")
      File.write(sub_f, <<~FLIST)
        // Nested filelist comment
        -v ${RTL_DIR}/FIFO.v
      FLIST
      File.write(main_f, <<~FLIST)
        +incdir+${RTL_DIR}
        +libext+.v
        -f sub.f
        ${RTL_DIR}/FIFO3.v
      FLIST

      parser = FileListParser.new(env: { "RTL_DIR" => SAMPLE_RTL_DIR })
      parsed = parser.parse(main_f)

      assert_includes parsed[:include_dirs], SAMPLE_RTL_DIR
      assert_includes parsed[:files], File.join(SAMPLE_RTL_DIR, "FIFO.v")
      assert_includes parsed[:files], File.join(SAMPLE_RTL_DIR, "FIFO3.v")
    end
  end

  def test_connection_checker_api
    checker = ConnectionChecker.new(
      top_module: "FIFO3",
      rtl_files: [File.join(SAMPLE_RTL_DIR, "FIFO3.v")],
      port_only_files: [File.join(SAMPLE_RTL_DIR, "FIFO.v")],
      include_dirs: [SAMPLE_RTL_DIR],
      hierarchical: false,
      verbose: false
    )

    _out, err = capture_quiet { checker.run }
    assert_equal "", err
  end

  def test_cli_version_and_hierarchical_check
    stdout, stderr, status = Open3.capture3(RUBY_BIN, CLI_BIN, "--version")
    assert status.success?, stderr
    assert_equal "v-rtl-check-connection #{VRtlComposer::VERSION}", stdout.strip

    flist = File.join(REPO_ROOT, "samples", "04_connection_check", "design.f")
    stdout, stderr, status = Open3.capture3(RUBY_BIN, CLI_BIN, "-a", "-f", flist, "ABTOP")
    assert status.success?, "CLI failed: #{stderr}"
    assert_includes stdout, "Check  (ABTOP)"
    refute_includes stderr, "ERROR"
  end

  def test_cli_returns_nonzero_for_missing_module
    _stdout, _stderr, status = Open3.capture3(
      RUBY_BIN, CLI_BIN, "NON_EXISTENT_MOD", File.join(SAMPLE_RTL_DIR, "FIFO.v")
    )
    refute status.success?
  end
end
