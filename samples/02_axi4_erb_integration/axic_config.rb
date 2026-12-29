# Copyright (c) 2017-2026 Junichiro Minamitani
# Supported by Verification Technology Inc.
#
# Configuration parameters for the 4-Master x 2-Slave AXI4 interconnect (AXIC)
# and AXI4 slave memory model (AxiBusSlave).

AXIC_CONFIG = {
  address_width:        32,
  data_width:           32,
  master_id_width:      4,
  slave_id_width:       6,
  axi3:                 false, # AXI4
  read_data_interleave: true,

  master_port_configuration: [
    { write_address_fifo_depth: 2, write_data_fifo_depth:   2, read_address_fifo_depth: 2, read_data_fifo_depth:   2 },
    { write_address_fifo_depth: 2, write_data_fifo_depth:  32, read_address_fifo_depth: 2, read_data_fifo_depth:  32 },
    { write_address_fifo_depth: 2, write_data_fifo_depth: 128, read_address_fifo_depth: 2, read_data_fifo_depth: 128 },
    { write_address_fifo_depth: 2, write_data_fifo_depth: 128, read_address_fifo_depth: 2, read_data_fifo_depth: 128 },
  ],

  slave_port_configuration: [
    {
      write_address_fifo_depth: 8,
      write_data_fifo_depth:    256,
      read_address_fifo_depth:  8,
      read_data_fifo_depth:     256,
      address_mask:             0x08000000,
      address:                  0x00000000,
    },
    {
      write_address_fifo_depth: 4,
      write_data_fifo_depth:    128,
      read_address_fifo_depth:  4,
      read_data_fifo_depth:     128,
      address_mask:             0x08000000,
      address:                  0x08000000,
    },
  ],
}.freeze

AXI_SLAVE_CONFIG = {
  axi3:                  false, # AXI4
  id_width:              6,
  address_width:         32,
  data_width:            32,
  read_data_interlave:   true,
  page_mask:             0xffff0000,
  bank_address_mask:     0x0000e000,
  bank_address: [
    0x00000000,
    0x00002000,
    0x00004000,
    0x00006000,
    0x00008000,
    0x0000a000,
    0x0000c000,
    0x0000e000,
  ],
  latency_counter_width: 8,
  cas_latency:           5,
  ras_latency:           10,
  read_write_tat:        20,
  cam_depth:             8,
}.freeze
