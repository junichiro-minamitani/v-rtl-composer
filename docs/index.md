# V-RTL Composer Documentation

**English** | [日本語](./ja/index.md)

Welcome to the documentation for **V-RTL Composer** — a Ruby library and CLI toolkit for RTL (Verilog HDL, VHDL, and SystemC) integration, refactoring, transformation, and connection checking.

* Copyright (c) 2017-2026 Junichiro Minamitani
* Supported by Verification Technology Inc.

## Table of Contents

### Guides

1. **[Overview](./overview.md)**
   What V-RTL Composer can do, design philosophy, benefits, combining with ERB templates, and an overview of the operation classes.
2. **[Getting Started](./getting-started.md)**
   Installation, environment setup, basic workflow, sample scripts, and how to execute them.
3. **[RTL Compatibility & Limitations](./compatibility.md)**
   Supported Verilog HDL, VHDL, and SystemC specifications, compiler directives, notes, and known limitations.
4. **[Connection Check CLI (`v-rtl-check-connection`)](./vrtl-check.md)**
   Command-line usage, options, filelist syntax, and programmatic API (`ConnectionChecker`, `FileListParser`).

### API Reference

5. **[Operations & Helper API Reference](./api-reference/operations.md)**
   Detailed reference for `TopGenerator`, `ModuleGenerator`, `HierarchicalInstance`, `HierarchicalOperation`, `ModuleRefactoring`, `HierarchicalThroughPort`, `BufferInsertion`, `ExtractConnectInfo`, `Obfuscation`, `ConnectionChecker`, `FileListParser`, DSL helper methods (`helpers/helper_method.rb`), and operation/helper file overview.
6. **[Core API Reference](./api-reference/core.md)**
   Detailed reference for the core RTL model classes (`RtlFile`, `VerilogFile`, `VhdlFile`, `VerilogLineReader`, `VerilogObject`, `VerilogModule`, ports, parameters, instances, declarations, expressions, left-hand expressions) and core file architecture overview.

---

## Library Architecture (3 Layers)

V-RTL Composer is organized into three layers under `lib/v_rtl_composer/`:

| Layer | Path | Responsibility |
| :--- | :--- | :--- |
| **Core** | `lib/v_rtl_composer/core/` (incl. `VHDL/`, `SystemC/`) | Lexers, parsers, static RTL AST models, evaluation environment, and file I/O. |
| **Operations** | `lib/v_rtl_composer/operations/` | High-level integration, multi-module generation, refactoring, buffer insertion, hierarchical port pull-up, connection checking, CSV export, and obfuscation. |
| **Helpers** | `lib/v_rtl_composer/helpers/` | Concise DSL methods wrapping connection specifications, bit ranges, and inline RTL parsing. |

See also the project [README](../README.md).
