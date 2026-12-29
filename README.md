# V-RTL Composer

**English** | [日本語](README.ja.md)

**V-RTL Composer** is a Ruby library and CLI toolkit for parsing, integrating, refactoring, transforming, and verifying RTL designs (Verilog HDL, VHDL, and SystemC).

* Copyright (c) 2017-2026 Junichiro Minamitani
* Supported by Verification Technology Inc.
* License: [MIT](LICENSE)

## Overview & Design Philosophy

### The Problem with Traditional Assembly Flows

Traditional SoC integration tools are often built around **metadata-first** workflows—typically requiring designers to describe module ports and interconnections in spreadsheets (Excel) and convert them into IP-XACT XML before generating RTL.

While this approach aims for standardization, it introduces significant friction during active RTL development:

1. **Fragmented Sources of Truth**: Designers must keep hand-written RTL, Excel sheets, and generated XMLs in sync.
2. **Poor Version Control**: Binary or heavily formatted spreadsheets break meaningful `git diff`, code reviews, and branch merging.
3. **Slow Iteration / Painful ECOs**: Adding a single port or inserting a buffer between subsystems requires navigating multiple regeneration steps rather than editing a few lines of code.

### The V-RTL Composer Approach: Code-First & Correct-by-Construction

V-RTL Composer is designed **by RTL designers, for RTL designers**. Instead of imposing a heavy intermediate format, it treats Verilog RTL itself as the primary data model and exposes it as structured Ruby objects.

| Aspect | Excel + IP-XACT Flow | V-RTL Composer Flow |
| :--- | :--- | :--- |
| **Primary Input** | Excel spreadsheets / XML | Existing Verilog RTL + Ruby DSL |
| **Version Control (`git diff`)** | Difficult / Unreadable | Clean, line-by-line text diff |
| **ECO / Refactoring** | Slow (Excel → XML → RTL) | Instant (Scripted hierarchy manipulation) |
| **Verification** | Late (after full generation) | Immediate (via API or `v-rtl-check-connection` CLI) |

### Synergy with Template Engines (e.g., ERB)

V-RTL Composer deliberately **does not bundle a template engine**. Instead, it separates two distinct responsibilities:

* **Text Generation (The Craftsman — e.g., ERB)**: Handles flexible, parameterized RTL code generation for repetitive logic or custom bus wrappers.
* **Structural Integrity (The Architect — V-RTL Composer)**: Parses the resulting RTL, manages hierarchy connections, executes refactoring, and guarantees zero structural errors (unconnected ports, width mismatches, etc.).

By decoupling these roles, you get the **flexibility of templating** without sacrificing the **correctness of structural checking**.

## Key Features

* **Top-Module Integration**: Generate top-level and multi-hierarchy RTL modules using a concise Ruby DSL (`TopGenerator`, `ModuleGenerator`). Supports **regular-expression matching** for instance names, instance port names, and module port names, along with **automatic module port generation**, net renaming, and bit-splitting for concise bulk bus wiring.
* **Connection Verification (CLI & API)**: Perform fast single-level or full-hierarchy RTL connection checking via the `v-rtl-check-connection` CLI (supporting EDA filelists `-f`/`-y`/`+incdir+` and `--port_only` mode) or the Ruby API (`ConnectionChecker`)—ideal for CI without commercial linter licenses.
* **Hierarchical RTL Obfuscation**: Perform AST-based hierarchical obfuscation across signals, variables, instances, submodule names, ports, and parameters while preserving top-module ports and parameters (`Obfuscation`).
* **Hierarchical Refactoring**: Regroup instances across hierarchies into new submodules (e.g., for power domains), automatically uniquifying multiply-instantiated modules (`ModuleRefactoring`).
* **Hierarchical Net Pull-Up**: Pull deep internal nets from lower hierarchies up to top-level module ports (e.g., for FPGA debug / ILA or simulation visibility), automatically uniquifying shared submodules (`HierarchicalThroughPort`).
* **Buffer Insertion**: Bulk-insert parameterized buffer cells at module ports or instance ports using name or regular-expression matching (`BufferInsertion`).
* **Connectivity Extraction (`RTL → CSV`)**: Automatically export port-to-port connectivity to CSV (`ExtractConnectInfo`) for design reviews, documentation, and verification—inverting legacy Excel-first workflows.
* **Multi-Language RTL Support**: Verilog HDL (read/write), VHDL (read/write), and SystemC (`SC_MODULE` port read).

## Quick Start

### Requirements

* Ruby >= 3.0

### Installation

```bash
gem install v_rtl_composer
```

Or run directly from a local checkout:

```bash
ruby -Ilib -rv_rtl_composer your_script.rb
```

### CLI Connection Check

```bash
v-rtl-check-connection -a -i ./rtl TopModule top_module.v sub_a.v sub_b.v
```

## Documentation

Start with the [Documentation Index (English)](docs/index.md) or [ドキュメント目次 (日本語)](docs/ja/index.md), or jump directly to a topic:

* [Overview & Design Philosophy (incl. ERB workflow)](docs/overview.md)
* [Getting Started & Sample Scripts](docs/getting-started.md)
* [RTL Compatibility & Limitations](docs/compatibility.md)
* [Connection Check CLI (`v-rtl-check-connection`)](docs/vrtl-check.md)
* [Operations & Helper API Reference](docs/api-reference/operations.md)
* [Core API Reference](docs/api-reference/core.md)

## Repository Structure

```text
lib/
├── v_rtl_composer.rb                 # Main entrypoint
└── v_rtl_composer/
    ├── version.rb                    # Gem version
    ├── core/                         # RTL parser, AST models, file I/O (Verilog, VHDL, SystemC)
    ├── operations/                   # High-level RTL generation, refactoring, verification
    └── helpers/                      # Concise DSL helper methods
bin/
└── v-rtl-check-connection            # CLI for RTL connection checking
samples/
├── shared/                           # Shared AXI3/AXI4 & APB bus specs and AXI4 interconnect template/primitives
├── sample_data/                      # Sample input RTL files
├── 01_basic_usage/                   # Multi-module generation (ModuleGenerator + separated DSL)
├── 02_axi4_erb_integration/          # ERB + V-RTL Composer AXI4 interconnect & subsystem integration
├── 03_obfuscation/                   # Hierarchical RTL obfuscation (Obfuscation)
├── 04_connection_check/              # v-rtl-check-connection CLI usage sample
└── 05_other_samples/                 # Buffer insertion, refactoring, through-port, parsing, and legacy reference
test/                                 # Minitest automated test suite
docs/                                 # Documentation (English & Japanese)
```

## License

Released under the [MIT License](LICENSE).
