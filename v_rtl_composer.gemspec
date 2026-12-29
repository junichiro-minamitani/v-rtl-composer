# Copyright (c) 2017-2026 Junichiro Minamitani
# Supported by Verification Technology Inc.

require_relative "lib/v_rtl_composer/version"

Gem::Specification.new do |spec|
  spec.name          = "v_rtl_composer"
  spec.version       = VRtlComposer::VERSION
  spec.authors       = ["Junichiro Minamitani"]

  spec.summary       = "Ruby library and CLI for RTL (Verilog/VHDL/SystemC) top-module integration, refactoring, and connection checking."
  spec.description   = "V-RTL Composer is a Ruby toolkit for parsing, integrating, refactoring, buffer insertion, hierarchical port extraction, obfuscation, and connection verification of Verilog, VHDL, and SystemC RTL designs. Supported by Verification Technology Inc."
  spec.homepage      = "https://github.com/junichiro-minamitani/v-rtl-composer"
  spec.license       = "MIT"
  spec.required_ruby_version = ">= 3.0"

  spec.metadata = {
    "source_code_uri"       => spec.homepage,
    "bug_tracker_uri"       => "#{spec.homepage}/issues",
    "changelog_uri"         => "#{spec.homepage}/blob/main/CHANGELOG.md",
    "rubygems_mfa_required" => "true"
  }

  spec.files = (
    Dir.glob("{lib,bin,docs}/**/*").select { |f| File.file?(f) } +
    %w[CHANGELOG.md LICENSE README.md README.ja.md]
  ).sort

  spec.bindir        = "bin"
  spec.executables   = ["v-rtl-check-connection"]
  spec.require_paths = ["lib"]
end
