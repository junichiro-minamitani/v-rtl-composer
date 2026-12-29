# Copyright (c) 2017-2026 Junichiro Minamitani
# Supported by Verification Technology Inc.
#
# ERB rendering context and Verilog declaration/naming helpers for AXIC.v.erb.
# Encapsulates helper methods inside AxicRenderer so they do not pollute the
# global namespace or collide with samples/shared/bus_spec.rb.

require "erb"

class AxicRenderer
  attr_reader :address_width,
              :data_width,
              :master_id_width,
              :slave_id_width,
              :axi3,
              :read_data_interleave,
              :master_port_configuration,
              :slave_port_configuration,
              :num_of_master_port,
              :num_of_slave_port

  # Preserve legacy spelling referenced inside AXIC.v.erb body
  alias read_data_ineterleave read_data_interleave

  def initialize(config)
    @address_width             = config.fetch(:address_width, 32)
    @data_width                = config.fetch(:data_width, 32)
    @master_id_width           = config.fetch(:master_id_width, 4)
    @slave_id_width            = config.fetch(:slave_id_width, 6)
    @axi3                      = config.fetch(:axi3, false)
    @read_data_interleave      = config.fetch(:read_data_interleave, true)
    @master_port_configuration = config.fetch(:master_port_configuration)
    @slave_port_configuration  = config.fetch(:slave_port_configuration)
    @num_of_master_port        = @master_port_configuration.length
    @num_of_slave_port         = @slave_port_configuration.length
  end

  def render(template_path = File.expand_path("AXIC.v.erb", __dir__))
    ERB.new(File.read(template_path), trim_mode: "<>").result(binding)
  end

  private

  # Build channel-grouped AXI3/AXI4 port attribute map
  def axi_port(mode = :master, id_width = 4, addr_width = 32, data_width = 32, axi3 = false)
    if mode == :master
      master = :input
      slave  = :output
    else
      master = :output
      slave  = :input
    end

    write_address_channel = {
      "AWID"    => { direction: master, bit_width: id_width },
      "AWADDR"  => { direction: master, bit_width: addr_width },
      "AWLEN"   => { direction: master, bit_width: (axi3 ? 4 : 8) },
      "AWSIZE"  => { direction: master, bit_width: 3 },
      "AWBURST" => { direction: master, bit_width: 2 },
      "AWVALID" => { direction: master, bit_width: 1 },
      "AWREADY" => { direction: slave,  bit_width: 1 },
    }

    write_data_channel = {
      "WDATA"   => { direction: master, bit_width: data_width },
      "WSTRB"   => { direction: master, bit_width: data_width / 8 },
      "WLAST"   => { direction: master, bit_width: 1 },
      "WVALID"  => { direction: master, bit_width: 1 },
      "WREADY"  => { direction: slave,  bit_width: 1 },
    }
    write_data_channel["WID"] = { direction: master, bit_width: id_width } if axi3

    write_response_channel = {
      "BID"     => { direction: slave,  bit_width: id_width },
      "BRESP"   => { direction: slave,  bit_width: 2 },
      "BVALID"  => { direction: slave,  bit_width: 1 },
      "BREADY"  => { direction: master, bit_width: 1 },
    }

    read_address_channel = {
      "ARID"    => { direction: master, bit_width: id_width },
      "ARADDR"  => { direction: master, bit_width: addr_width },
      "ARLEN"   => { direction: master, bit_width: (axi3 ? 4 : 8) },
      "ARSIZE"  => { direction: master, bit_width: 3 },
      "ARBURST" => { direction: master, bit_width: 2 },
      "ARVALID" => { direction: master, bit_width: 1 },
      "ARREADY" => { direction: slave,  bit_width: 1 },
    }

    read_data_channel = {
      "RID"     => { direction: slave,  bit_width: id_width },
      "RDATA"   => { direction: slave,  bit_width: data_width },
      "RRESP"   => { direction: slave,  bit_width: 2 },
      "RLAST"   => { direction: slave,  bit_width: 1 },
      "RVALID"  => { direction: slave,  bit_width: 1 },
      "RREADY"  => { direction: master, bit_width: 1 },
    }

    {
      write_address_channel:  write_address_channel,
      write_data_channel:     write_data_channel,
      write_response_channel: write_response_channel,
      read_address_channel:   read_address_channel,
      read_data_channel:      read_data_channel,
    }
  end

  def bit_range(bit_width)
    bit_width > 1 ? ("[%2d:0]" % [bit_width - 1]) : "      "
  end

  def net_declaration(port_name, port_attr, &change_name)
    port_name = change_name.call(port_name) if change_name.is_a?(Proc)
    "%-8s  %s" % [bit_range(port_attr[:bit_width]), port_name]
  end

  def port_declaration(port_name, port_attr, &change_name)
    "%-8s  %s" % [port_attr[:direction], net_declaration(port_name, port_attr, &change_name)]
  end

  def wire_declaration(port_name, port_attr, &change_name)
    "wire  %s;" % [net_declaration(port_name, port_attr, &change_name)]
  end

  def master_side_port_name(port_index, basename)
    "master_port%03d_%s" % [port_index, basename]
  end

  def slave_side_port_name(port_index, basename)
    "slave_port%03d_%s" % [port_index, basename]
  end

  def master_fifo_out_net_name(port_index, basename)
    "master_fifo_%03d_%s" % [port_index, basename]
  end

  def master_write_req_net_name(port_index, basename)
    "master_wreq_%03d_%s" % [port_index, basename]
  end

  def write_sync_out_net_name(port_index, basename)
    "write_sync_out_%03d_%s" % [port_index, basename]
  end

  def request_arbiter_out_net_name(port_index, basename)
    "request_arbiter_out_%03d_%s" % [port_index, basename]
  end

  def slave_fifo_in_net_name(port_index, basename)
    "slave%d_fifo_in_%s" % [port_index, basename]
  end

  def slave_fifo_out_net_name(port_index, basename)
    "slave%d_fifo_out_%s" % [port_index, basename]
  end

  def response_arbiter_in_net_name(master_index, slave_index, basename)
    "response_from_slave%d_to_master%03d_%s" % [slave_index, master_index, basename]
  end

  def response_fifo_arbiter_in_net_name(port_index, basename)
    "response_master%d_arbiter_in_%s" % [port_index, basename]
  end

  def response_master_fifo_in_net_name(port_index, basename)
    "response_master%03d_fifo_in_%s" % [port_index, basename]
  end
end
