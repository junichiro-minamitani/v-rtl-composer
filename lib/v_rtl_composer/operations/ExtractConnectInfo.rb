# Copyright (c) 2017-2026 Junichiro Minamitani
# Supported by Verification Technology Inc.

module VRtlComposer
  class ExtractConnectInfo
    include LogMessage

    def initialize(modName)
      if modName.is_a?(String) then
        modName = VerilogModule.find(modName)
      end
      if modName.is_a?(VerilogModule) then
        @topModule = modName
      else
        raise VerilogImplementationError.new("VerilogModule '#{modName}' is not found")
      end
    end


    def write_to_csv(fileName)
      portConnectionByNetName = {}
      portConnectionExpression = []

      # Input ports
      @topModule.findInputPortByName(/.*/).each do |port|
        portConnectionByNetName[port.name] = [port]
      end

      # Instance output ports
      @topModule.findInstanceByName(/.*/).each do |inst|
        inst.findOutputPortByName(/.*/).each do |port|
          if expr = port.expression then
            if expr.is_a?(LhsVariable) then
              portConnectionByNetName[expr.name] = [port]
            else
              portConnectionExpression.push(port)
            end
          end
        end
      end

      # Output ports
      @topModule.findOutputPortByName(/.*/).each do |port|
        if connect = portConnectionByNetName[port.name] then
          connect.push(port)
        end
      end

      # Instance input ports
      @topModule.findInstanceByName(/.*/).each do |inst|
        inst.findInputPortByName(/.*/).each do |port|
          if expr = port.expression then
            if expr.is_a?(VariableReference) then
              if connect = portConnectionByNetName[expr.name] then
                connect.push(port)
              end
            else
              portConnectionExpression.push(port)
            end
          end
        end
      end

      csv = File.open(fileName,"w")

      portConnectionByNetName.each do |netName, connection|
        startPort = connection[0]
        connection[1..-1].each do |endPort|

          # Instance names

          if startPort.is_a?(InstancePort) then
            startInst = startPort.parent.name
          else # ModulePort
            startInst = ""
          end

          if endPort.is_a?(InstancePort) then
            endInst = endPort.parent.name
          else # ModulePort
            endInst = ""
          end

          start_port_bitwidth = startPort.bitWidth(@topModule.evalEnv)
          end_port_bitwidth = endPort.bitWidth(@topModule.evalEnv)

          if start_port_bitwidth == end_port_bitwidth then
            # Ports have the same bit width
            csv.puts([startInst,startPort.name,endInst,endPort.name,""].join(","))
          else
            # Handle bit width mismatch

            # Port bit offset
            if startPort.bitRange then
              start_port_offset = startPort.bitRange.lsb(@topModule.evalEnv)
            else
              start_port_offset = 0
            end

            if endPort.bitRange then
              end_port_offset = endPort.bitRange.lsb(@topModule.evalEnv)
            else
              end_port_offset = 0
            end

            # Connected net bit offset
            if startPort.is_a?(InstancePort) then
              if startPort.expression.bitSelector then
                start_port_expr_offset = startPort.expression.bitSelector.lsb(@topModule.evalEnv)
              else
                start_port_expr_offset = 0
              end
            else # ModulePort
              start_port_expr_offset = start_port_offset
            end

            if endPort.is_a?(InstancePort) then
              if endPort.expression.bitSelector then
                end_port_expr_offset = endPort.expression.bitSelector.lsb(@topModule.evalEnv)
              else
                end_port_expr_offset = 0
              end
            else # ModulePort
              end_port_expr_offset = end_port_offset
            end

            # Add bit selection to the wider port to match the narrower port's bit range
            if start_port_bitwidth >  end_port_bitwidth then
              start_port_lsb = end_port_expr_offset - start_port_expr_offset + start_port_offset
              start_port_msb = start_port_lsb + end_port_bitwidth - 1

              if start_port_msb > start_port_lsb then
                if startPort.leftBig?(@topModule.evalEnv) then
                  startPortText = startPort.name + "[#{start_port_msb}:#{start_port_lsb}]"
                else
                  startPortText = startPort.name + "[#{start_port_lsb}:#{start_port_msb}]"
                end
              else
                startPortText = startPort.name + "[#{start_port_lsb}]"
              end
              endPortText = endPort.name
            else
              end_port_lsb = start_port_expr_offset - end_port_expr_offset + end_port_offset
              end_port_msb = end_port_lsb + start_port_bitwidth - 1

              if end_port_msb > end_port_lsb then
                if endPort.leftBig?(@topModule.evalEnv) then
                  endPortText = endPort.name + "[#{end_port_msb}:#{end_port_lsb}]"
                else
                  endPortText = endPort.name + "[#{end_port_lsb}:#{end_port_msb}]"
                end
              else
                endPortText = endPort.name + "[#{end_port_lsb}]"
              end
              startPortText = startPort.name
            end

            csv.puts([startInst,startPortText,endInst,endPortText,""].join(","))
          end
        end
      end

      portConnectionExpression.each do |port|
        if port.is_a?(InstancePort) then
          inst = port.parent.name
        else # ModulePort
          inst = ""
        end
        csv.puts([inst,port.name,"","","\"#{port.expression}\""].join(","))
      end

      csv.close
    end

  end
end
