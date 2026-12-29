# RTL Compatibility & Limitations

**English** | [日本語](./ja/compatibility.md)

* Copyright (c) 2017-2026 Junichiro Minamitani
* Supported by Verification Technology Inc.

[← Back to Documentation Index](./index.md)

---

## Input RTL Specifications

This library supports RTL descriptions at the level commonly used for logic synthesis and supports Verilog file input/output, VHDL file input/output, and SystemC file input.

Additionally, this library can load only the port definition portion when loading an RTL file (ignoring everything other than the port definition part).

> **Note on Vivado Block Design**: Vivado Block Design (`.bd` / `.bxml` / `.xci`) is **not supported** in this version.

### Default Recognized File Extensions (`RtlFile`)

| Language | Default Extensions | Direction |
| :--- | :--- | :--- |
| Verilog / SystemVerilog | `.v`, `.sv`, `.vp` (include files: `.vh`, `.svh`, `.inc`, `.h`) | Read / Write |
| VHDL | `.vhd`, `.vhdl` | Read / Write |
| SystemC | `.sc`, `.cpp` (configurable via `RtlFile.set_systemc_file_extensions`) | Port-Only Read |

---

## Supported Specifications

### Verilog Description

1. Module definition
2. Parameter/port definitions support both the old (Verilog-1995) and 2001 specifications.
3. Variable/Net definitions: `reg`, `wire`, `integer`, `genvar`
4. `assign` statement, module instance statement, `always` block, `task`/`function` definition, `generate` block, `defparam` statement
5. `if` statement, `for` statement, `case` statement, assignment statements
6. Operators: `!`, `~`, `*`, `**`, `/`, `%`, `+`, `-`, `<<`, `>>`, `<<<`, `>>>`, `<`, `<=`, `>`, `>=`, `==`, `!=`, `===`, `!==`, `&`, `^`, `|`, `&&`, `||`, `?:`
7. Compiler directives: `` `define ``, `` `undef ``, `` `ifdef ``, `` `ifndef ``, `` `else ``, `` `endif ``, `` `include `` (however, `` `timescale ``, `` `begin_keywords ``, and `` `end_keywords `` are simply ignored)
8. Comments: `//`, `/* ... */` (`/* ... */` comments support nesting)

#### Notes

- This library performs comment deletion, `` `ifdef `` processing, `` `include `` file extraction, macro replacement, and delay description deletion when loading RTL files, so these descriptions are not included in the output RTL file after loading.
- This library does not read lines enclosed in `//skip_section_begin` ~ `//skip_section_end` in RTL files.

### VHDL Description

1. `entity` definition, `architecture` definition, `package` definition
2. The types of variables are `signal`, `variable`, `constant`.
3. Variable types include `std_logic`, `std_logic_vector`, and user-defined types. `type` and `subtype` statements allow specifying array, enum, record, or range types.
4. `library` statement, `use` statement. If you want to use a user-created package, you need to load the package beforehand.
5. `component` statement, assignment statement, `process` statement, component instance statement, `function` definition, `type` statement, `subtype` statement, `if` statement, `for` statement, `case` statement, `generate` statement
6. Comments: `--`

### SystemC Description

1. `SC_MODULE` definition
2. Port types are `sc_clk`, `sc_in`, `sc_out`, `sc_inout`
3. Variable/net types are `unsigned`, `sc_bit`, `sc_logic`, `sc_int`, `sc_uint`, `sc_bigint`, `sc_biguint`, `sc_bv`, `sc_lv`, `bool`
4. Specifying bit width by template
5. `#include`, `#define`, `#ifdef`

---

## Limitations

### Verilog HDL

#### `inout` Port

This library correctly handles the `inout` port for Verilog file input/output, connection checking, and Top module integration functions.

However, for other functions (hierarchical refactoring, hierarchical net pull-up, buffer insertion, obfuscation, etc.), handling the `inout` port has not been confirmed. It is likely that it will not work correctly in many cases.

#### `function`

This library requires function calls with arguments `()` and cannot be omitted.

This library does not support `return` statements (in Verilog; note VHDL `return` statements are handled).

This library does not perform connection checks for global variables (`wire`, `reg`, etc.) referenced within function definitions. This library also does not properly generate split/port for global variables referenced within function definitions during hierarchical refactoring functions.

#### `task`

This library requires the `()` argument in the task call and cannot be omitted.

Connection checks for actual arguments are not performed correctly.

Connection checks for global variables referenced within the definition (`wire`, `reg`, etc.) are not performed. Split/port generation of the relevant global variable does not work correctly with hierarchical refactoring features.

#### `parameter`

If the parameter setting is a string, ignore it. Even if ignored, file input and output will proceed normally.

#### `defparam`

Only the parameter settings for instances within the module where the `defparam` description exists are enabled; parameter settings for instances in lower hierarchies are not processed. In the following example, `Inst0.DATAWIDTH` is enabled, but `Inst0.ABUF.BUFDEPTH` is ignored. Also, if the `defparam` setting value is a string, it is ignored. Even if ignored, file input and output will proceed normally.

```verilog
ModuleA Inst0 (...);
defparam Inst0.DATAWIDTH = 32;
defparam Inst0.ABUF.BUFDEPTH = 8;
```

If the parameter name specified in the instance definition is identical to the parameter name specified in `defparam`, the `defparam` specification takes precedence.

```verilog
ModuleA #(.A(1)) Inst0 (...);
defparam Inst0.A = 2;
```

### VHDL

#### Variable Names, Module Names, etc.

During import, variable names, module names, function names, type names, etc., are case-insensitive (uppercase and lowercase are not distinguished). All output VHDL identifiers are converted to uppercase.

---

## Related Documentation

* [Overview](./overview.md)
* [Getting Started](./getting-started.md)
* [Core API Reference](./api-reference/core.md)
* [Operations API Reference](./api-reference/operations.md)
