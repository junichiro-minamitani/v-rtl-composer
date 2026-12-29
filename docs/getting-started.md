# Getting Started

**English** | [日本語](./ja/getting-started.md)

* Copyright (c) 2017-2026 Junichiro Minamitani
* Supported by Verification Technology Inc.

[← Back to Documentation Index](./index.md)

---

## Requirements & Installation

### Requirements

- **Ruby 3.0 or later** (tested on Ruby 3.3)

### Install via RubyGems

```bash
gem install v_rtl_composer
```

### Run from a Local Repository Checkout

If you are developing or running directly from the cloned repository without installing the gem:

```bash
ruby -Ilib -rv_rtl_composer your_script.rb
```

Or require the library inside your Ruby script:

```ruby
require "v_rtl_composer"
include VRtlComposer # Brings classes and DSL helpers into scope
```

> **Namespace isolation**: All classes, modules, and DSL helpers (`VRtlComposer::DSL`) are scoped under `module VRtlComposer` so `require "v_rtl_composer"` does not pollute the global Ruby namespace. Add `include VRtlComposer` for concise DSL scripting, or qualify classes explicitly (e.g., `VRtlComposer::ModuleGenerator.new`).
>
> **Note for legacy scripts**: A compatibility shim is provided at `lib/v_rtl_composer/library.rb`, which requires `v_rtl_composer` and includes `VRtlComposer` into the top-level namespace.

---

## Basic Workflow

Most V-RTL Composer scripts follow a four-step pipeline using `ModuleGenerator`:

```ruby
require "v_rtl_composer"
include VRtlComposer

# 1. Configure input search paths and output directory
RtlFile.set_read_directory_path(["./rtl"])
RtlFile.set_write_directory("./output")

# 2. Load existing RTL modules (:port_only skips internal behavioral logic)
RtlFile.read("FIFO.v", :port_only)
RtlFile.read("REG.v", :port_only)

# 3. Describe module composition using the declarative Ruby DSL
commands = [
  ["MY_TOP",
    [ModulePort, [[:input, "clk"], [:input, "reset"]]],

    [Instance, "FIFO", "u_fifo"],
    [Instance, "REG",  "u_reg"],

    # Connect instance ports explicitly (with optional expression transformation).
    # In Connection rules, instance names, instance port names, and module port names
    # can all be matched with regular expressions (Regexp), and module ports can be
    # auto-generated (via generate_ModulePort or automatic promotion of open ports).
    [Connection, start_InstancePort("u_reg", "enable"), generate_Net,
                 find_InstancePort("u_fifo", "write", change_expression { |net| "#{net.name}[0]" })],

    # Tie off unused inputs (matched by Regexp) or explicitly leave ports open
    [Connection, start_InstancePort("u_reg", /mode/),  set_all_bit(0)],
    [Connection, start_InstancePort("u_fifo", "full"), leave_open],
  ],
]

# 4. Run ModuleGenerator
#    Automatically links instances, connects matching port names (e.g., clk/reset),
#    promotes remaining open ports to MY_TOP, writes MY_TOP.v, and runs check_design.
gen = ModuleGenerator.new
commands.each { |cmd| gen.generate(cmd) }

# (Optional) Export port-to-port connectivity to CSV
ExtractConnectInfo.new("MY_TOP").write_to_csv("./output/connect_info.csv")
```

> **Tip**: `ModuleGenerator` invokes `TopGenerator` internally and enables automatic same-name port connection and top-level port promotion by default. You can disable either behavior with `set_skip_auto_instance_port_connection` or `set_skip_auto_module_port_generation`, or use [`TopGenerator`](./api-reference/operations.md#topgenerator-class) directly when you need low-level control.

For connection verification from the command line without writing a Ruby script, see the [`v-rtl-check-connection` CLI Guide](./vrtl-check.md).

---

## Samples

This section explains the sample scripts located under the `samples/` directory and how to run them.

### Directory Layout

```text
samples/
├── shared/
│   ├── bus_spec.rb                     # Shared AXI3/AXI4 and APB bus specifications
│   └── axic/                           # Shared AXI4 interconnect ERB template & RTL primitives
├── sample_data/
│   └── RTL/                            # Sample input RTL files
├── 01_basic_usage/
│   ├── 01_generate_submodules.rb       # Step 1: Submodule skeleton generation
│   ├── submodules_spec.rb              # Step 1 DSL (submodule port interfaces)
│   ├── 02_generate_top.rb              # Step 2: Top-module integration & CSV export
│   └── top_spec.rb                     # Step 2 DSL (ATOP instances & connections)
├── 02_axi4_erb_integration/
│   ├── 01_generate_axic.rb             # Step 1: ERB AXI4 interconnect generation & check
│   ├── 02_generate_dut.rb              # Step 2: ERB AXI4 master/slave + DUTTOP integration
│   ├── axic_config.rb                  # AXI4 interconnect & slave configuration parameters
│   ├── dut_spec.rb                     # Step 2 DSL (4M x 2S AXI4 subsystem)
│   ├── templates/                      # Parameterized AxiBusMaster & AxiBusSlave ERB templates
│   └── submodules/                     # Supporting Verilog submodules
├── 03_obfuscation/
│   └── obfuscate_rtl.rb                # Hierarchical RTL obfuscation sample (Obfuscation)
├── 04_connection_check/
│   ├── design.f                        # Sample EDA-style filelist
│   └── run_check.sh                    # v-rtl-check-connection CLI usage sample
└── 05_other_samples/
    ├── buffer_insertion.rb             # Buffer insertion sample
    ├── hierarchical_through_port.rb    # Hierarchical net pull-up sample
    ├── rebuild_structure.rb            # Hierarchical refactoring sample
    ├── expand_generate_block.rb        # Generate block expansion sample
    ├── parse_signal_list_hier.rb       # Hierarchical signal/cross-reference JSON export
    ├── parse_parameter.json            # JSON config for parse_signal_list_hier.rb
    ├── parse_signal_list.rb            # Single-module signal and instance listing
    └── legacy/
        └── top_module_generation.rb    # Legacy reference sample (direct TopGenerator usage)
```

### Sample Descriptions

#### Basic Usage (`samples/01_basic_usage/`)

- **Step 1 (`01_generate_submodules.rb` + `submodules_spec.rb`)**: Generates port-only submodule skeletons (`A0`–`A3`, `AXIMBUF`, `REG`) from shared AXI/APB bus specifications (`samples/shared/bus_spec.rb`) and common clock/reset/mode ports.
- **Step 2 (`02_generate_top.rb` + `top_spec.rb`)**: Reads the generated submodules together with existing `FIFO.v` in `:port_only` mode, assembles and connects the top module `ATOP` using `ModuleGenerator`, runs static connection checks, and exports connectivity to CSV via `ExtractConnectInfo`.

#### AXI4 ERB Integration (`samples/02_axi4_erb_integration/`)

- **Step 1 (`01_generate_axic.rb`)**: Generates a 4-Master × 2-Slave **AXI4** interconnect (`AXIC.v`) from `samples/shared/axic/AXIC.v.erb` using Ruby's `ERB` and verifies its structural connectivity with V-RTL Composer.
- **Step 2 (`02_generate_dut.rb` + `dut_spec.rb`)**: Generates parameterized AXI4 master/slave RTL modules from ERB templates, assembles `DUTTOP.v` with `ModuleGenerator` using Regexp bulk AXI4 wiring (`axi_port(false)`), verifies connectivity, and exports `connect_info.csv`.

#### Hierarchical RTL Obfuscation (`samples/03_obfuscation/`)

- `obfuscate_rtl.rb`: Runs AST-based hierarchical obfuscation on `FIFO3` and its `FIFO` submodule using `Obfuscation`, preserving top-level ports and parameters while renaming internal signals, functions, `generate` labels, instances, and submodules, and writes `rename_map.json`.

#### Connection Check CLI (`samples/04_connection_check/`)

- `design.f` + `run_check.sh`: Demonstrates RTL connection checking with the `v-rtl-check-connection` CLI tool, covering both single-level checks (`--port_only`) and full hierarchical checks via a filelist (`-a -f design.f`).

#### Other Samples (`samples/05_other_samples/`)

- `buffer_insertion.rb`: Inserts buffer instances (`BUFWRAP`) at module ports or instance ports using `BufferInsertion`.
- `hierarchical_through_port.rb`: Pulls internal nets in a lower hierarchy up to the top level using `HierarchicalThroughPort`. Multiply-instantiated modules along the target path are uniquified (copied under a new name) before modification.
- `rebuild_structure.rb`: Hierarchical refactoring example using `ModuleRefactoring`. Aggregates multiple instances into a single submodule (for example, to generate modules corresponding to power domains). Multiply-instantiated modules to be modified are copied under an alias before changes are applied.
- `expand_generate_block.rb`: Expands Verilog `generate` block descriptions with an overridden parameter value (`expandGenerateBlock`).
- `parse_signal_list_hier.rb` + `parse_parameter.json`: Traverses a module hierarchy and exports ports, signals, instances, and signal cross-references to JSON.
- `parse_signal_list.rb`: Parses a module, expands `generate` blocks, and prints ports, variables, and instances to stdout.
- `legacy/top_module_generation.rb` *(legacy reference)*: Older top-module generation sample calling `TopGenerator` directly (including `OutputMux` / `InputDemux` and inline HDL merging). Kept for reference only; for normal use, use `ModuleGenerator` (`samples/01_basic_usage/`), which invokes `TopGenerator` internally.

### How to Execute

Run any sample from the repository root (or from inside each sample directory):

```bash
# Basic usage (Step 1: submodule skeletons -> Step 2: top-module integration)
ruby samples/01_basic_usage/01_generate_submodules.rb
ruby samples/01_basic_usage/02_generate_top.rb

# AXI4 ERB + V-RTL Composer integration (Step 1: AXIC -> Step 2: DUTTOP)
ruby samples/02_axi4_erb_integration/01_generate_axic.rb
ruby samples/02_axi4_erb_integration/02_generate_dut.rb

# Hierarchical RTL obfuscation
ruby samples/03_obfuscation/obfuscate_rtl.rb

# CLI connection check sample
./samples/04_connection_check/run_check.sh

# Other feature samples
ruby samples/05_other_samples/buffer_insertion.rb
ruby samples/05_other_samples/hierarchical_through_port.rb
ruby samples/05_other_samples/rebuild_structure.rb
ruby samples/05_other_samples/expand_generate_block.rb
ruby samples/05_other_samples/parse_signal_list_hier.rb samples/05_other_samples/parse_parameter.json
ruby samples/05_other_samples/parse_signal_list.rb

# Legacy TopGenerator reference sample
ruby samples/05_other_samples/legacy/top_module_generation.rb
```

Generated Verilog HDL, CSV, and JSON files are written into an `output/` subdirectory inside each sample directory (for example, `samples/01_basic_usage/output/01_generate_submodules/`, `samples/01_basic_usage/output/02_generate_top/`, and `samples/02_axi4_erb_integration/output/02_generate_dut/`). Each script automatically creates its output directory and loads `v_rtl_composer` from the local `lib/` directory if present (falling back to the installed gem).

---

## Next Steps

* [RTL Compatibility & Limitations](./compatibility.md)
* [Connection Check CLI (`v-rtl-check-connection`)](./vrtl-check.md)
* [Operations & Helper API Reference](./api-reference/operations.md)
* [Core API Reference](./api-reference/core.md)
