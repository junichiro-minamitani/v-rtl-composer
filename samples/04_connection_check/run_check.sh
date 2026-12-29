#!/usr/bin/env bash
# Copyright (c) 2017-2026 Junichiro Minamitani
# Supported by Verification Technology Inc.
#
# Sample script demonstrating usage of the v-rtl-check-connection CLI tool.

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
RTL_DIR="${SCRIPT_DIR}/../sample_data/RTL"
LOCAL_BIN="${SCRIPT_DIR}/../../bin/v-rtl-check-connection"

if [[ -x "${LOCAL_BIN}" ]]; then
  VRTL_CHECK="${LOCAL_BIN}"
else
  VRTL_CHECK="v-rtl-check-connection"
fi

echo "=== Example 1: Single-level connection check of FIFO3 (submodules read in port-only mode) ==="
"${VRTL_CHECK}" \
  "${RTL_DIR}/FIFO3.v" \
  --port_only \
  "${RTL_DIR}/FIFO.v"

echo ""
echo "=== Example 2: Full hierarchical connection check of ABTOP using filelist (-a -f design.f) ==="
"${VRTL_CHECK}" -a -f "${SCRIPT_DIR}/design.f" ABTOP
