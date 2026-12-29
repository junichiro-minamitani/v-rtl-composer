# Copyright (c) 2017-2026 Junichiro Minamitani
# Supported by Verification Technology Inc.

require "rake/testtask"
require "fileutils"

Rake::TestTask.new(:test) do |t|
  t.libs << "test"
  t.libs << "lib"
  t.test_files = FileList["test/test_*.rb"]
  t.warning = false
end

desc "Run all sample scripts as a smoke test and clean generated outputs"
task :samples do
  scripts = [
    %w[samples/01_basic_usage/01_generate_submodules.rb],
    %w[samples/01_basic_usage/02_generate_top.rb],
    %w[samples/02_axi4_erb_integration/01_generate_axic.rb],
    %w[samples/02_axi4_erb_integration/02_generate_dut.rb],
    %w[samples/03_obfuscation/obfuscate_rtl.rb],
    %w[samples/05_other_samples/buffer_insertion.rb],
    %w[samples/05_other_samples/hierarchical_through_port.rb],
    %w[samples/05_other_samples/rebuild_structure.rb],
    %w[samples/05_other_samples/expand_generate_block.rb],
    %w[samples/05_other_samples/parse_signal_list_hier.rb samples/05_other_samples/parse_parameter.json],
    %w[samples/05_other_samples/parse_signal_list.rb],
    %w[samples/05_other_samples/legacy/top_module_generation.rb],
  ]

  begin
    scripts.each do |cmd|
      sh(RbConfig.ruby, *cmd)
    end
    sh("bash", "samples/04_connection_check/run_check.sh")
  ensure
    Dir.glob("samples/*/output/*").each do |entry|
      next if File.basename(entry) == ".gitkeep"

      FileUtils.rm_rf(entry)
    end
  end
end

task default: :test
