# 01 Basic Usage: Submodule Generation & Top-Module Integration

This sample demonstrates the standard V-RTL Composer workflow split into two clear steps:

1. **Step 1 — Generate Submodule Skeletons (`01_generate_submodules.rb` + `submodules_spec.rb`)**:
   Generates port-only skeleton RTL modules (`A0`–`A3`, `AXIMBUF`, `REG`) from shared AXI/APB bus specifications and common clock/reset/mode port definitions.
2. **Step 2 — Assemble & Connect Top Module (`02_generate_top.rb` + `top_spec.rb`)**:
   Reads the generated submodules together with the existing `FIFO.v` in `:port_only` mode, instantiates and wires them into `ATOP` (including bulk AXI port matching, net renaming, bit-splitting, tie-offs, and explicit open-port annotations), verifies connectivity, and exports port-to-port connectivity to CSV (`connect_info.csv`).

## Files

- `01_generate_submodules.rb` — Step 1 runner script (generates `A0.v`–`A3.v`, `AXIMBUF.v`, `REG.v`).
- `submodules_spec.rb` — Step 1 separated DSL (`submodule_commands`).
- `02_generate_top.rb` — Step 2 runner script (loads submodules + `FIFO.v`, generates `ATOP.v` and `connect_info.csv`).
- `top_spec.rb` — Step 2 separated DSL (`top_commands`).
- `../shared/bus_spec.rb` — Shared AXI and APB bus port specifications and search patterns reused across samples.
- `../sample_data/RTL/` — Input RTL directory (`FIFO.v` is loaded in Step 2).

## How to Run

From the repository root:

```bash
# Step 1: Generate submodule skeletons
ruby samples/01_basic_usage/01_generate_submodules.rb

# Step 2: Assemble top module ATOP and export connectivity CSV
ruby samples/01_basic_usage/02_generate_top.rb
```

Or from this directory:

```bash
cd samples/01_basic_usage
ruby 01_generate_submodules.rb
ruby 02_generate_top.rb
```

## Output

Generated files are written into separate subdirectories under `samples/01_basic_usage/output/`:

- **Step 1** (`samples/01_basic_usage/output/01_generate_submodules/`): `A0.v`, `A1.v`, `A2.v`, `A3.v`, `AXIMBUF.v`, `REG.v`
- **Step 2** (`samples/01_basic_usage/output/02_generate_top/`): `ATOP.v`, `connect_info.csv`
