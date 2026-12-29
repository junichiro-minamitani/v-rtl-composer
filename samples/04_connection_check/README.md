# 04 Connection Check: `v-rtl-check-connection` CLI Sample

This sample demonstrates how to verify RTL connectivity from the command line using `v-rtl-check-connection` (`bin/v-rtl-check-connection`).

## Files

- `design.f` — Sample EDA-style filelist listing `ABTOP_pre.v` and its submodules under `../sample_data/RTL/`.
- `run_check.sh` — Executable script demonstrating both single-level (`--port_only`) and full hierarchical (`-a -f design.f`) connection checks.

## How to Run

Run both examples using the provided script:

```bash
./samples/04_connection_check/run_check.sh
```

Or invoke `v-rtl-check-connection` directly from the repository root:

```bash
# Single-level check of FIFO3 (FIFO.v parsed in port-only mode)
./bin/v-rtl-check-connection samples/sample_data/RTL/FIFO3.v \
  --port_only samples/sample_data/RTL/FIFO.v

# Full hierarchical check of ABTOP using the filelist
./bin/v-rtl-check-connection -a -f samples/04_connection_check/design.f ABTOP
```

If you installed V-RTL Composer as a gem (`gem install v_rtl_composer`), replace `./bin/v-rtl-check-connection` with `v-rtl-check-connection`.

For full CLI options and filelist directives, see [Connection Check CLI (`v-rtl-check-connection`)](../../docs/vrtl-check.md).
