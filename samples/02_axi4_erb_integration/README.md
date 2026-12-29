# 02 AXI4 ERB Integration: Parameterized AXI4 Interconnect & Subsystem

* Copyright (c) 2017-2026 Junichiro Minamitani
* Supported by Verification Technology Inc.

This sample demonstrates the **ERB + V-RTL Composer** workflow described in [Overview & Design Philosophy](../../docs/overview.md#synergy-with-template-engines-eg-erb):

1. **Step 1 — Generate & Check AXI4 Interconnect (`01_generate_axic.rb`)**:
   Uses Ruby's standard `ERB` template engine to generate a parameterized 4-Master × 2-Slave **AXI4** interconnect (`AXIC.v`) from [`../shared/axic/AXIC.v.erb`](../shared/axic/AXIC.v.erb), then loads `AXIC.v` and its RTL primitives (`../shared/axic/lib/*.v`) into V-RTL Composer to run static structural connectivity checks.
2. **Step 2 — Generate AXI4 Masters/Slaves & Assemble `DUTTOP` (`02_generate_dut.rb` + `dut_spec.rb`)**:
   Generates parameterized AXI4 bus master (`AxiBusMaster.v`, `AxiBusMaster1.v`) and slave (`AxiBusSlave.v`) RTL modules from ERB templates, loads them together with `AXIC.v` in `:port_only` mode, wires all 4 AXI4 masters and 2 AXI4 slaves to `AXIC` using Regexp bulk matching (`axi_port(false)`), promotes per-instance control/status ports with `generate_ModulePort`, verifies connectivity, and exports `connect_info.csv`.

## Files

- `01_generate_axic.rb` — Step 1 runner script (`axic_config.rb` + `AxicRenderer` + `AXIC.v.erb` → `AXIC.v` + V-RTL Composer `check_design`).
- `02_generate_dut.rb` — Step 2 runner script (ERB → `AxiBusMaster*.v` / `AxiBusSlave.v`, `ModuleGenerator` → `DUTTOP.v` + `connect_info.csv`).
- `axic_config.rb` — Separated AXI4 interconnect (`AXIC_CONFIG`) and slave memory-model (`AXI_SLAVE_CONFIG`) parameters.
- `dut_spec.rb` — Step 2 separated DSL (`dut_commands`) defining instances, `InstanceParameter` overrides, AXI4 bulk wiring, and control/status port promotion.
- `templates/AxiBusMaster.v.erb` — Parameterized AXI4 bus master ERB template (reused for both 8-channel `AxiBusMaster` and 2-channel `AxiBusMaster1`).
- `templates/AxiBusSlave.v.erb` — Parameterized AXI4 bus slave memory-model ERB template.
- `submodules/` — Supporting Verilog submodules (`DRAMC_model.v`, `ReadBusMaster.v`, `WriteBusMaster.v`, `dgen.v`).
- `../shared/axic/` — Shared AXI4 interconnect renderer (`axic_renderer.rb`), ERB template (`AXIC.v.erb`), and RTL primitives (`lib/*.v`).
- `../shared/bus_spec.rb` — Shared AXI3/AXI4 and APB bus specifications (`axi_port(false)` for AXI4).

## How to Run

From the repository root:

```bash
# Step 1: Generate AXIC.v from ERB and verify its connectivity
ruby samples/02_axi4_erb_integration/01_generate_axic.rb

# Step 2: Generate AXI4 master/slave RTL, assemble DUTTOP.v, and export CSV
ruby samples/02_axi4_erb_integration/02_generate_dut.rb
```

Or from this directory:

```bash
cd samples/02_axi4_erb_integration
ruby 01_generate_axic.rb
ruby 02_generate_dut.rb
```

You can also run the `v-rtl-check-connection` CLI on the generated `DUTTOP.v`:

```bash
./bin/v-rtl-check-connection \
  samples/02_axi4_erb_integration/output/02_generate_dut/DUTTOP.v \
  --port_only \
  samples/02_axi4_erb_integration/output/01_generate_axic/AXIC.v \
  samples/02_axi4_erb_integration/output/02_generate_dut/AxiBusMaster.v \
  samples/02_axi4_erb_integration/output/02_generate_dut/AxiBusMaster1.v \
  samples/02_axi4_erb_integration/output/02_generate_dut/AxiBusSlave.v
```

## Output

- **Step 1** (`samples/02_axi4_erb_integration/output/01_generate_axic/`): `AXIC.v`
- **Step 2** (`samples/02_axi4_erb_integration/output/02_generate_dut/`): `AxiBusMaster.v`, `AxiBusMaster1.v`, `AxiBusSlave.v`, `DUTTOP.v`, `connect_info.csv`
