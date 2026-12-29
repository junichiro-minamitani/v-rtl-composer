# Overview & Design Philosophy

**English** | [日本語](./ja/overview.md)

* Copyright (c) 2017-2026 Junichiro Minamitani
* Supported by Verification Technology Inc.

[← Back to Documentation Index](./index.md)

---

## The Problem with Traditional Assembly Flows

Traditional SoC integration tools are often built around **metadata-first** workflows—typically requiring designers to describe module ports and interconnections in spreadsheets (Excel) and convert them into IP-XACT XML before generating RTL.

While this approach aims for standardization, it introduces significant friction during active RTL development:

1. **Fragmented Sources of Truth**: Designers must keep hand-written RTL, Excel sheets, and generated XMLs in sync.
2. **Poor Version Control**: Binary or heavily formatted spreadsheets break meaningful `git diff`, code reviews, and branch merging.
3. **Slow Iteration / Painful ECOs**: Adding a single port or inserting a buffer between subsystems requires navigating multiple regeneration steps rather than editing a few lines of code.

---

## The V-RTL Composer Approach: Code-First & Correct-by-Construction

V-RTL Composer is designed **by RTL designers, for RTL designers**. Instead of imposing a heavy intermediate format, it treats Verilog RTL itself as the primary data model and exposes it as structured Ruby objects.

| Aspect | Excel + IP-XACT Flow | V-RTL Composer Flow |
| :--- | :--- | :--- |
| **Primary Input** | Excel spreadsheets / XML | Existing Verilog RTL + Ruby DSL |
| **Version Control (`git diff`)** | Difficult / Unreadable | Clean, line-by-line text diff |
| **ECO / Refactoring** | Slow (Excel → XML → RTL) | Instant (Scripted hierarchy manipulation) |
| **Verification** | Late (after full generation) | Immediate (via API or `v-rtl-check-connection` CLI) |

### Architectural Strengths

Because V-RTL Composer parses RTL source code into structured Ruby objects (an Abstract Syntax Tree with evaluated parameter environments and net connectivity) rather than manipulating plain text, it provides three key engineering advantages:

1. **Full Power of Ruby as a Hardware Integration Language**:
   Bus specifications (such as AXI or APB), naming conventions, loops, regular-expression port matching, and spreadsheet/JSON-driven configurations can be written directly in Ruby without inventing a separate proprietary scripting language.
2. **AST-Level Consistency Checking**:
   Because every module, port, parameter, instance, wire, and expression is parsed into core objects (`VerilogModule`, `ModulePort`, `Instance`, `Connection`, etc.), V-RTL Composer evaluates parameter expressions, resolves bit widths, and detects unconnected ports, undriven nets, multiple drivers, and bit-width mismatches immediately after generation or refactoring.
3. **Layered Extensibility**:
   - **Core Layer** (`lib/v_rtl_composer/core/`): Static RTL models, parsers/writers for Verilog/VHDL/SystemC, and fundamental consistency operations.
   - **Operations Layer** (`lib/v_rtl_composer/operations/`): Ready-to-use workflows such as top-level integration, hierarchical refactoring, buffer insertion, net pull-up, connection checking, CSV extraction, and obfuscation.
   - **Helpers Layer** (`lib/v_rtl_composer/helpers/`): Concise DSL wrappers (`start_InstancePort`, `generate_Net`, `change_name`, `BitRange`, `BitSelect`, etc.) that keep integration scripts readable.

---

## Synergy with Template Engines (e.g., ERB)

V-RTL Composer deliberately **does not bundle a template engine**. Instead, it separates two distinct responsibilities:

* **Text Generation (The Craftsman — e.g., ERB)**: Handles flexible, parameterized RTL code generation for repetitive logic or custom bus wrappers (for example, an AXI interconnect with configurable master/slave counts, FIFO depths, and address maps, or parameterized bus masters/slaves using `.v.erb` → `.v`).
* **Structural Integrity (The Architect — V-RTL Composer)**: Parses the resulting RTL (`RtlFile.read`), manages hierarchy connections (`TopGenerator` / `ModuleGenerator`), executes refactoring or buffer insertion, and guarantees zero structural errors (unconnected ports, width mismatches, etc.) via `check_design` or `ConnectionChecker`.

By decoupling these roles, you get the **flexibility of templating** without sacrificing the **correctness of structural checking**.

A typical combined workflow looks like this:

```ruby
require "erb"
require "v_rtl_composer"
include VRtlComposer

# 1. Generate parameterized leaf/interconnect RTL from ERB templates
template = File.read("AXIC.v.erb")
File.write("generated_RTL/AXIC.v", ERB.new(template, trim_mode: "-").result(binding))

# 2. Load generated & hand-written RTL into V-RTL Composer
RtlFile.set_read_directory_path(["./generated_RTL", "./submodules"])
RtlFile.set_write_directory("./generated_RTL")
["AXIC.v", "SubModuleA.v", "SubModuleB.v"].each { |f| RtlFile.read(f) }

# 3. Compose top module and verify all connections
gen = ModuleGenerator.new
gen.generate([
  "DUTTOP",
  [Instance, "AXIC", "u_axic"],
  [Instance, "SubModuleA", "u_sub_a"],
  # ... connection rules ...
])
```

This separation keeps template logic focused on micro-architecture while V-RTL Composer guarantees structural connectivity across the entire subsystem. For a complete runnable AXI4 example, see [`samples/02_axi4_erb_integration/`](../samples/02_axi4_erb_integration/README.md).

---

## What This Library Can Do

This library is broadly composed of an operation class group and a core class group, with the operation classes providing the following features:

- Top module integration (RTL generation)
- Hierarchical refactoring tailored to power domains and similar conditions
- Inserting buffers and similar devices
- Pull up lower-hierarchy nets to the top-level module ports
- Obfuscation

You can implement operation class functionality using the core API.

---

## Summary of Operation Classes

For full method signatures and usage details, see the [Operations & Helper API Reference](./api-reference/operations.md).

- **`TopGenerator`**: Integration function for a Top module.
- **`TopGeneratorConnectInfo`**: Describes input information (connection information) for Top module integration. Wrapped by helper methods and not used directly.
- **`HierarchicalInstance`**: Represents a hierarchical instance name.
- **`HierarchicalOperation`**: Common base class for hierarchical processing.
- **`ModuleGenerator`**: Integrates multiple Top modules at once.
- **`ModuleRefactoring`**: Hierarchical refactoring functionality; aggregates multiple instances into a single module.
- **`HierarchicalThroughPort`**: Pulls lower-hierarchy nets up to the top-level module ports.
- **`BufferInsertion`**: Inserts buffers (module instances) at module ports or module instance ports.
- **`ExtractConnectInfo`**: Outputs connection information within a module in CSV format.
- **`Obfuscation`**: Hierarchically obfuscates signal, variable, instance, submodule, port, and parameter names (preserving top-module ports and parameters).
- **`ConnectionChecker` / `FileListParser`**: Parses EDA filelists and runs single-level or hierarchical RTL connection verification (also exposed via [`v-rtl-check-connection`](./vrtl-check.md)).

---

## Next Steps

* [Getting Started](./getting-started.md) — Installation, basic workflow, and sample scripts
* [RTL Compatibility & Limitations](./compatibility.md) — Supported HDL syntax and limitations
* [Operations API Reference](./api-reference/operations.md) — Complete operations & DSL reference
* [Core API Reference](./api-reference/core.md) — Complete core AST & file I/O reference
