# Copyright (c) 2017-2026 Junichiro Minamitani
# Supported by Verification Technology Inc.

module VRtlComposer
  class BufferInsertion
    include LogMessage

    def initialize(vmod)
      if vmod.is_a?(String) then
        vname = vmod
        unless vmod = VerilogModule.find(vname) then
          raise VerilogImplementationError.new("BufferInsertion.new() module not found: #{vname}")
        end
      elsif !vmod.is_a?(VerilogModule) then
        raise VerilogImplementationError.new("BufferInsertion.new() argument must be String or VerilogModule: #{vmod}")
      end

      @topModule = vmod
      @topModule.build
      @topModule.connect

      @instanceNameGenerator = Proc.new{|net,num| "%s_%06d" % [@bufferCell.name,num]}
      @netNameGenerator = Proc.new{|net| "#{net.name}_buf"}

      @instanceNumber = 0
    end

    def set_buffer_cell(cell)
      if cell.is_a?(String) then
        cellname = cell
        unless cell = VerilogModule.find(cellname) then
          raise VerilogImplementationError.new("BufferInsertion.set_buffer_cell() module not found: #{cellname}")
        end
      elsif !cell.is_a?(VerilogModule) then
        raise VerilogImplementationError.new("BufferInsertion.set_buffer_cell() argument must be String or VerilogModule: #{cell}")
      end
      @bufferCell = cell
    end

    def set_buffer_cell_port_name(input_port_name, output_port_name)
      unless input_port_name.is_a?(String) && output_port_name.is_a?(String) then
        raise VerilogImplementationError.new("BufferInsertion.set_buffer_cell_port_name() argument must be String : #{input_port_name}, #{output_port_name}")
      end

      @bufferCell_input_portName = input_port_name
      @bufferCell_output_portName = output_port_name
    end

    def set_buffer_cell_parameter_name(paraName)
      unless paraName.is_a?(String) then
        raise VerilogImplementationError.new("BufferInsertion.set_buffer_cell_parameter_name() argument must be String: #{paraName}")
      end
      @bufferCell_parameter_name = paraName
    end

    def set_instance_name_generator(&generator)
      if generator.is_a?(Proc) then
        @instanceNameGenerator = generator
      end
    end

    def generateInstanceName(net)
      newName = @instanceNameGenerator.call(net, @instanceNumber)
      @instanceNumber += 1
      return newName
    end

    def set_net_name_generator(&generator)
      if generator.is_a?(Proc) then
        @netNameGenerator = generator
      end
    end

    def check_parameters
      unless @topModule.is_a?(VerilogModule) then
        raise VerilogImplementationError.new("BufferInsertion.insert_buffer() top module is not defined")
      end
      unless @bufferCell.is_a?(VerilogModule) then
        raise VerilogImplementationError.new("BufferInsertion.insert_buffer() buffer cell is not defined")
      end
      unless @bufferCell.findPortByName(@bufferCell_input_portName) then
        raise VerilogImplementationError.new("BufferInsertion.insert_buffer() input port is not found: #{@bufferCell_input_portName}")
      end
      unless @bufferCell.findPortByName(@bufferCell_output_portName) then
        raise VerilogImplementationError.new("BufferInsertion.insert_buffer() output portis  not found: #{@bufferCell_output_portName}")
      end
      unless @bufferCell_parameter_name.is_a?(String) then
        raise VerilogImplementationError.new("BufferInsertion.insert_buffer() parameter name must be string: #{@bufferCell_parameter_name}")
      end
    end



    def insert_buffer_at_instance_port(instanceFindPattern, portFindPattern)
      check_parameters
      unless instanceList = @topModule.findInstanceByName(instanceFindPattern) then
        raise VerilogImplementationError.new("BufferInsertion.insert_buffer() instance is not found: #{instanceFindPattern}")
      end

      if instanceList.is_a?(Instance) then
        instanceList = [instanceList]
      end

      instanceList.each do |instance|
        unless portList = instance.findPortByName(portFindPattern) then
          raise VerilogImplementationError.new("BufferInsertion.insert_buffer() port '#{portFindPattern}' is not found on instance: #{instance.name}")
        end
        if portList.is_a?(InstancePort) then
          portList = [portList]
        end

        portList.each do |port|
          if connection = port.connectedNet() then

            if connection.length == 1 then
              net_decl = connection.first.declaration
            else
              net_decl = Wire.new(port)
            end

            old_expression = port.expression
            bitwidth = port.bitWidth(instance.evalEnv)

            if bitwidth > 1 then
              bitRange = BitRangeDefinition.new(NumberConstant.new(bitwidth-1, :integer),:":",NumberConstant.new(0, :integer))
            else
              bitRange = nil
            end

            # Instantiate buffer cell
            new_buf_instName = generateInstanceName(net_decl)
            new_buf_inst = Instance.new(@bufferCell, new_buf_instName)
            @topModule.add(new_buf_inst)
            new_buf_inst.add(InstanceParameter.new(@bufferCell_parameter_name, NumberConstant.new(bitwidth, :integer)))

            # Get buffer ports
            buf_input_port  = new_buf_inst.findPortByName(@bufferCell_input_portName)
            buf_output_port = new_buf_inst.findPortByName(@bufferCell_output_portName)

            # Create a new net
            new_netName = @netNameGenerator.call(net_decl)
            new_net = Wire.new(new_netName)
            new_net.add(bitRange) if bitRange
            @topModule.add(new_net)

            # Connect to buffer instance
            if port.direction == :input then
              buf_input_net = old_expression
              buf_output_net = LhsVariable.new(new_netName)
              port_new_net =  VariableReference.new(new_netName)
            else
              port_new_net = LhsVariable.new(new_netName)
              buf_input_net = VariableReference.new(new_netName)
              buf_output_net = old_expression
            end

            port.disconnect

            buf_input_port.add(buf_input_net)
            buf_output_port.add(buf_output_net)
            port.add(port_new_net)
          else
            printWarning "BufferInsertion.insert_buffer() instance '#{instance.name}' port '#{portFindPattern}' connection open "
          end
        end
      end

    rescue Exception => e
      printError "#{e.class}: #{e}"
    end

    def insert_buffer_at_module_port(portFindPattern)
      check_parameters
      unless portList = @topModule.findPortByName(portFindPattern) then
        raise VerilogImplementationError.new("BufferInsertion.insert_buffer() port '#{portFindPattern}' is not found on instance: #{instance.name}")
      end
      if portList.is_a?(ModulePort) then
        portList = [portList]
      end

      portList.each do |port|
        if connection = port.connectedNet() then

          bitwidth = port.bitWidth(@topModule.evalEnv)

          if bitwidth > 1 then
            bitRange = BitRangeDefinition.new(NumberConstant.new(bitwidth-1, :integer),:":",NumberConstant.new(0, :integer))
          else
            bitRange = nil
          end

          # Instantiate buffer cell
          new_buf_instName = generateInstanceName(port)
          new_buf_inst = Instance.new(@bufferCell, new_buf_instName)
          @topModule.add(new_buf_inst)
          new_buf_inst.add(InstanceParameter.new(@bufferCell_parameter_name, NumberConstant.new(bitwidth, :integer)))

          # Get buffer ports
          buf_input_port  = new_buf_inst.findPortByName(@bufferCell_input_portName)
          buf_output_port = new_buf_inst.findPortByName(@bufferCell_output_portName)

          # Create a new net
          new_netName = @netNameGenerator.call(port)
          new_net = Wire.new(new_netName)
          new_net.add(bitRange) if bitRange
          @topModule.add(new_net)

          # Connect to buffer instance
          if port.direction == :input then
            buf_input_net = VariableReference.new(port.name)
            buf_output_net = LhsVariable.new(new_netName)
          else
            buf_input_net = VariableReference.new(new_netName)
            buf_output_net = LhsVariable.new(port.name)
          end

          buf_input_port.add(buf_input_net)
          buf_output_port.add(buf_output_net)

          # Reconnect existing net references
          connection.connectList.each do |var|
            unless var.is_a?(ModulePort) || var.is_a?(PortDeclaration) then
              var.setName(new_netName)
            end
          end

        else
          printWarning "BufferInsertion.insert_buffer() module port '#{portFindPattern}' connection open "
        end
      end

    rescue Exception => e
      printError "#{e.class}: #{e}"
    end

    def check_design
      @topModule.build
      @topModule.connect
      @topModule.check

    rescue Exception => e
      printError "#{e.class}: #{e}"
    end

    def write_module()
      RtlFile.write(@topModule)
    end

  end
end
