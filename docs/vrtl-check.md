# Connection Check CLI (`v-rtl-check-connection`)

**English** | [日本語](./ja/vrtl-check.md)

* Copyright (c) 2017-2026 Junichiro Minamitani
* Supported by Verification Technology Inc.

[← Back to Documentation Index](./index.md)

---

## Overview

`v-rtl-check-connection` is a command-line RTL connection checking tool included with V-RTL Composer (`bin/v-rtl-check-connection`). Unlike a general-purpose linter, it focuses specifically on structural connectivity checks (unconnected ports, undriven/multi-driven nets, bit-width mismatches, and missing instances/modules).

The underlying logic is also available programmatically through the `ConnectionChecker` and `FileListParser` classes in the [Operations API Reference](./api-reference/operations.md#connectionchecker-class).

---

## Usage

```bash
v-rtl-check-connection [options] <top_module_or_file> [rtl_files...]
```

When running directly from a local checkout:

```bash
./bin/v-rtl-check-connection [options] <top_module_or_file> [rtl_files...]
```

- The first positional argument can be either:
  - The **top module name** (e.g., `ABTOP`), followed by RTL filenames, **or**
  - The **top module filename** ending in `.v` or `.sv` (e.g., `ABTOP.v`), in which case the top module name is derived by stripping the extension and the file itself is included in the load list.
- Options may appear in any position (note that `--port_only` applies to arguments/filelists appearing *after* it).

---

## Options

| Option | Argument | Description |
| :--- | :--- | :--- |
| `-a`, `--all` | *(none)* | Perform hierarchical connection checks across all submodules (default checks only the top module). |
| `-p` | `FILES` | Read the specified files in port-only mode. Multiple files may be separated by `:`. |
| `-i` | `DIRS` | Add include search directories (used for `` `include `` resolution). Multiple directories may be separated by `:`. |
| `-f` | `FILELIST` | Read HDL file paths and directives from an EDA-style filelist file. Can be specified multiple times. |
| `-v` | `FILE` | Add a library HDL file. |
| `-y` | `DIR` | Add all HDL files (`.v`, `.sv`, `.vhd`, `.vhdl`) found in the specified directory. |
| `--port_only`, `--port-only` | *(none)* | Treat all files, `-f` filelists, `-v` files, and `-y` directories specified **after** this flag as port-only reads. |
| `--version` | *(none)* | Display the tool version and exit. |
| `-h`, `--help` | *(none)* | Display usage help and exit. |

> **Port-only read behavior**: In single-level check mode (without `-a`), non-top RTL files are automatically loaded with `:port_only, :all_parameter` to speed up parsing and avoid errors in lower-level behavioral code. With `-a`, files before `--port_only` are read in full while files after `--port_only` (or specified via `-p`) are read in port-only mode.

---

## Filelist Format (`-f`)

Each line in a filelist may contain **one** of the following directives (multiple directives on a single line are not supported). C++-style `//` comments and blank lines are ignored. Environment variables (`$VAR` and `${VAR}`) are expanded automatically.

```text
// Comments are ignored
+incdir+${RTL_DIR}/include
-f sub_design.f
-v ${RTL_DIR}/cell_lib.v
-y ${RTL_DIR}/lib_cells
${RTL_DIR}/top.v
${RTL_DIR}/sub_a.v
```

Supported directives:

- `<hdl_file>`: HDL source file path (resolved relative to the filelist's directory if found there, otherwise relative to the current working directory).
- `-f <filelist>`: Recursively include another filelist.
- `-v <hdl_file>`: Add a library HDL file.
- `-y <directory>`: Add all `.v`, `.sv`, `.vhd`, `.vhdl` files in the directory.
- `+incdir+<dir1>[+<dir2>...]`: Add one or more include directories (`+`-separated).
- `+libext+<ext>`: Accepted and ignored (supported extensions are `.v`, `.sv`, `.vhd`, `.vhdl`).

---

## Examples

### Single-Level Check of a Top Module

```bash
v-rtl-check-connection ABTOP ABTOP_pre.v --port_only FIFO.v AXIBUF0.v AXIBUF1.v REG.v
```

### Full Hierarchical Check Using a Filelist

```bash
RTL_DIR=./rtl v-rtl-check-connection -a -f design.f ABTOP
```

### Runnable Sample

A ready-to-run sample using the sample RTL files under `samples/sample_data/RTL/` is available in `samples/04_connection_check/`:

```bash
./samples/04_connection_check/run_check.sh
```

Or run the CLI directly with the sample filelist:

```bash
./bin/v-rtl-check-connection -a -f samples/04_connection_check/design.f ABTOP
```

### Programmatic Usage in Ruby

```ruby
require "v_rtl_composer"

parsed = VRtlComposer::FileListParser.new.parse("design.f")
checker = VRtlComposer::ConnectionChecker.new(
  top_module: "ABTOP",
  rtl_files: parsed[:files] + parsed[:library_files],
  port_only_files: [],
  include_dirs: parsed[:include_dirs],
  hierarchical: true
)
checker.run
```

---

## Related Documentation

* [Getting Started](./getting-started.md)
* [RTL Compatibility & Limitations](./compatibility.md)
* [Operations API Reference](./api-reference/operations.md)
