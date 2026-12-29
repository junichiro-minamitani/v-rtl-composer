# Changelog

All notable changes to **V-RTL Composer** will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [0.1.1] - 2026-12-29

### Changed

- Removed personal email address from copyright headers, documentation, and gemspec metadata.

## [0.1.0] - 2026-12-29

### Added

- Initial public open-source release under the MIT License (`v_rtl_composer` gem).
- Clean three-layer architecture under `lib/v_rtl_composer/` (`core/`, `operations/`, `helpers/`) fully isolated inside `module VRtlComposer` (with `VRtlComposer::DSL` and optional `include VRtlComposer`).
- Multi-HDL support: Verilog HDL (read/write), VHDL (read/write), and SystemC (`SC_MODULE` port read).
- Operation classes: `ModuleGenerator`, `TopGenerator`, `ModuleRefactoring`, `BufferInsertion`, `HierarchicalThroughPort`, `Obfuscation`, `ExtractConnectInfo`, `ConnectionChecker`, and `FileListParser`.
- Command-line connection checking tool `v-rtl-check-connection` supporting EDA-style filelists (`-f`, `-v`, `-y`, `+incdir+`) and `--port_only` mode.
- Bilingual documentation (English under `docs/` and Japanese under `docs/ja/`, plus `README.md` and `README.ja.md`).
- Runnable sample suite under `samples/` (`01_basic_usage`, `02_axi4_erb_integration`, `03_obfuscation`, `04_connection_check`, `05_other_samples`).
- Minitest automated test suite and GitHub Actions CI workflow.
