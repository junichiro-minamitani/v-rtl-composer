# 03 Obfuscation: Hierarchical RTL Obfuscation

* Copyright (c) 2017-2026 Junichiro Minamitani
* Supported by Verification Technology Inc.

This sample demonstrates AST-based hierarchical RTL obfuscation using `VRtlComposer::Obfuscation`.

`Obfuscation` **preserves top-module ports and parameters** (so existing testbenches and parent integrations continue to connect without changes) while obfuscating internal signals, variables, functions, `generate` labels, instance names, and submodule names/ports/parameters across the hierarchy.

## Files

- `obfuscate_rtl.rb` — Loads `FIFO3a.v` (`FIFO3`) and `FIFO.v` (`FIFO`), runs `Obfuscation`, writes the obfuscated RTL and `rename_map.json`, and verifies connectivity with `HierarchicalOperation`.

## How to Run

From the repository root:

```bash
ruby samples/03_obfuscation/obfuscate_rtl.rb
```

Or from this directory:

```bash
cd samples/03_obfuscation
ruby obfuscate_rtl.rb
```

You can also verify the generated obfuscated RTL with the CLI:

```bash
./bin/v-rtl-check-connection -a \
  samples/03_obfuscation/output/obfuscate_rtl/FIFO3.v \
  samples/03_obfuscation/output/obfuscate_rtl/OBF_MOD_1.v
```

## Output

Generated files are written to `samples/03_obfuscation/output/obfuscate_rtl/`:

- `FIFO3.v` — Obfuscated top module (top-level ports and `DATAWIDTH` parameter preserved).
- `OBF_MOD_1.v` — Obfuscated `FIFO` submodule (module name, ports, parameters, internal regs, and functions renamed).
- `rename_map.json` — Original-to-obfuscated identifier mapping.
