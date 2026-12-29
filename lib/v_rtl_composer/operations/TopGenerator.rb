# Copyright (c) 2017-2026 Junichiro Minamitani
# Supported by Verification Technology Inc.

module VRtlComposer
  class TopGenerator
    include LogMessage
    include DSL

    def initialize(modName)
      if modName.is_a?(String) then
        unless @topModule = VerilogModule.findModuleByName(modName) then
          @topModule = VerilogModule.new(modName)
        end
      elsif modName.is_a?(VerilogModule)
        @topModule = modName
      else
        raise VerilogImplementationError.new("#{self.class}.new(): argument must be module name string")
      end
      @module_port_auto_generation = false
      @skip_already_connected_ports = false
    end

    def set_module_port_auto_generation(f=true)
      @module_port_auto_generation = f
    end

    def generate(commandLine)
      unless commandLine.is_a?(Array) then
        errorMessage("argument must be Array")
      end

      command = commandLine.first
      length = commandLine.length

      if command == ModulePort || command == ModulePortArray then
        if length == 2 || length == 3 then
          if length == 3 then
            if commandLine[2].is_a?(Proc) then
              nameGenerator = commandLine[2]
            else
              errorMessage("argument is [#{command.to_s}, attributeList, nameGenerator]")
            end
          else
            nameGenerator = nil
          end

          port = ModulePortArray.new(commandLine[1], &nameGenerator)

          @topModule.add(port)
        else
          errorMessage("argument is [#{command.to_s}, attributeList, nameGenerator]")
        end

      elsif command == Parameter then
        if length == 3 then
          paraName = commandLine[1]
          valueText = commandLine[2].to_s
          verilog = VerilogSyntaxRule.new
          valueExpr = verilog.parseExpression(valueText)
          obj = ModuleParameter.new(paraName, valueExpr)
          @topModule.add(obj)
        else
          errorMessage("argument is [#{command.to_s}, parameterName, value]")
        end

      elsif command == Instance then
        if length == 3 then
          modName = commandLine[1]
          instName = commandLine[2]
          if vmod = VerilogModule.find(modName) then
            obj = Instance.new(vmod, instName)
          else
            obj = Instance.new(modName, instName)
            set_generate_module_flag(obj)
          end
          @topModule.add(obj)
        else
          errorMessage("argument is [#{command.to_s}, moduleName, instanceName]")
        end

      elsif command == InstanceParameter then
        if length == 4 then
          instName = commandLine[1]
          paraName = commandLine[2]
          valueText = commandLine[3].to_s
          verilog = VerilogSyntaxRule.new
          valueExpr = verilog.parseExpression(valueText)
          instParam = InstanceParameter.new(paraName, valueExpr)
          if inst = @topModule.findInstanceByName(instName) then
            inst.add(instParam)
          else
            errorMessage("instance not found: #{commandLine}")
          end
        else
          errorMessage("argument is [#{command.to_s}, instanceName, parameterName, value]")
        end

      elsif command == InstancePort || command == InstancePortArray then
        if length == 3 || length == 4 then
          instName = commandLine[1]

          if length == 4 then
            if commandLine[3].is_a?(Proc) then
              nameGenerator = commandLine[3]
            else
              errorMessage("argument is #{command.to_s}, instanceName, attributeList, nameGenerator]")
            end
          else
            nameGenerator = nil
          end

          if inst = @topModule.findInstanceByName(instName) then
            vmod = inst.moduleRef
            if @module_port_auto_generation || !vmod then
              port = InstancePortArray.new(commandLine[2], &nameGenerator)
              inst.add(port)
              set_generate_module_flag(inst)
              # Reflect in module definition
              if vmod then
                modPort = ModulePortArray.new(port)
                vmod.add(modPort)
              end
            elsif vmod
              errorMessage("can not change instance port of instance '#{inst.name} (module #{vmod.name})', need set_module_port_auto_generation(true)")
            end
          else
            errorMessage("instance not found: #{commandLine}")
          end
        else
          errorMessage("argument is [#{command.to_s}, instanceName, attributeList]")
        end

      elsif command == Connection then
        startPoint = nil
        connectNet = nil
        endPointList = []
        modulePortExist = false

        commandLine.each do |info|
          if info.is_a?(TopGeneratorConnectInfo) then
            if info.objectType == WireArray || info.objectType == Wire || info.objectType == NumberConstant then
              unless connectNet then
                connectNet = info
              else
                errorMessage("multiple Nets: #{commandLine}")
              end
            elsif info.type == :start then
              unless startPoint then
                startPoint = info
              else
                errorMessage("multiple Start-Ports: #{commandLine}")
              end
            elsif info.type == :find || info.type == :generate then
              endPointList.push(info)
            else 
              errorMessage("wrong argument:#{commandLine}")
            end

            if info.objectType == ModulePort || info.objectType == ModulePortArray then
              modulePortExist = true
            end

          elsif command != Connection then
            errorMessage("wrong argument: #{commandLine}")
          end
        end

        if connectNet.nil? then
          errorMessage("Net is not found in #{commandLine}")
        elsif connectNet.type == :start && startPoint then
          errorMessage("multiple Start-Points:#{commandLine}")
        end

        connect(startPoint, connectNet, endPointList, modulePortExist)

      elsif command == OutputMux || command == Multiplexer then
        if length == 4 || length == 5 then
          outputSignal = commandLine[1]
          oneHotEnables = commandLine[2]
          inputSignals  = commandLine[3]

          if length == 5 then
            option  = commandLine[4]
          else
            option  = :and_or
          end

          if outputSignal.is_a?(String) && oneHotEnables.is_a?(Array) && inputSignals.is_a?(Array) then
              if oneHotEnables.length == inputSignals.length then
                condClauseList = []
                inputSignals.length.times {|i| condClauseList.push([oneHotEnables[i], inputSignals[i]])}
                generate_multiplexer(outputSignal,condClauseList, option)
              else
                errorMessage("enable and input numbers mismatch: #{command.to_s}")
              end
          else
            errorMessage("argument is #{command.to_s}")
          end
        else
          errorMessage("argument is #{command.to_s}")
        end

      elsif command == InputDemux then
        if length == 4 || length == 5 then
          inputSignal = commandLine[1]
          oneHotEnables = commandLine[2]
          outputSignals  = commandLine[3]

          if inputSignal.is_a?(String) && oneHotEnables.is_a?(Array) && outputSignals.is_a?(Array) then
            if oneHotEnables.length == outputSignals.length then
              if length == 5 then
                activeLevels = commandLine[4]
                unless commandLine[4].is_a?(Array) && activeLevels.length == outputSignals.length then
                  errorMessage("argument is #{command.to_s}")
                end
              else
                activeLevels = [0] * outputSignals.length
              end

              condClauseList = []
              outputSignals.length.times do |i| 
                if outputSignals[i].is_a?(String) then
                  condClauseList.push([oneHotEnables[i], outputSignals[i], activeLevels[i]])
                elsif outputSignals[i].is_a?(Array) then
                  condClauseList.push([oneHotEnables[i], outputSignals[i][0], outputSignals[i][1]])
                end
              end
              generate_demultiplexer(inputSignal,condClauseList)
            else
              errorMessage("enable and output numbers mismatch: #{command.to_s}")
            end
          else
            errorMessage("argument is #{command.to_s}")
          end
        else
          errorMessage("argument is #{command.to_s}")
        end

      elsif command == Merge then
        if length == 2 then
          merge_verilog_string(commandLine[1])
        else
          errorMessage("argument is #{command.to_s}")
        end

      else
        errorMessage("wrong argument:#{commandLine}")
      end

      rescue => e
        printError(e)
        printError(commandLine.to_s) if $back_trace
        raise
    end

    def findNet(name, &getPattern)
      if name.is_a?(String) then
        if @topModule.file_type?(:vhdl) then
          new_name = name.sub(/\.\w+$/,"")
        else
          new_name = name
        end
      else
        new_name = name
      end
      @topModule.findNetByName(new_name, &getPattern)
    end

    def set_skip_already_connected_ports(f=true)
      @skip_already_connected_ports = f
    end

    def find_inst_port(inst, startPoint)
      inst_port_list = inst.findPortByName(startPoint.findPattern)
      if !inst_port_list || inst_port_list.is_a?(Array) && inst_port_list.empty? then
          errorMessage("Port is not found at Start-Point. info=#{startPoint}")
      end
      inst_port_list = [inst_port_list] unless inst_port_list.is_a?(Array)

      if @skip_already_connected_ports && !inst_port_list.empty? then
        inst_port_list.delete_if{|port| !port.is_a?(InstancePort) || port.expression}
        if inst_port_list.empty? then
          errorMessage("Specified port is already connected at Start-Point. info=#{startPoint}")
        end
      end
      if !inst_port_list.empty? then
        inst_port_list.delete_if{|port| port.leaveOpen?}
        if inst_port_list.empty? then
          errorMessage("Specified port is set to leave_open at Start-Point. info=#{startPoint}")
        end
      end
      inst_port_list
    end

    def connect(startPoint, connectNet, endPointList, modulePortExist)

      # Start point

      if startPoint then
        if startPoint.objectType == InstancePortArray then
          # Find instance
          startInst = @topModule.findInstanceByName(startPoint.instanceName)

          if startInst.is_a?(Instance) then
            # Find InstancePort
            inst_port_list = find_inst_port(startInst, startPoint)
            startPort = InstancePortArray.new(inst_port_list)
          elsif startInst.is_a?(Array) && startInst.length > 0 then
              startPort = InstancePortArray.new([])
              startInst.each do |inst|
                if inst.is_a?(Instance) then
                  inst_port_list = find_inst_port(inst, startPoint)
                  startPort.add(inst_port_list)
                end
              end
          else
            errorMessage("instance is not found at Start-Point, info=#{startPoint}")
          end

        elsif startPoint.objectType == ModulePortArray then
          # Find ModulePort
          startPort = ModulePortArray.new(@topModule.findPortByName(startPoint.findPattern))

        else
          errorMessage("wrong Start-Point, info=#{startPoint}")
        end

        if startPort.all_nil?() then
          errorMessage("port is not found at Start-Point, info=#{startPoint}")
        end
      end

      # Net generation/lookup

      if connectNet.type == :start then
        # When starting from a wire
        net = WireArray.new(findNet(connectNet.findPattern))
        if net.all_nil?() then
          errorMessage("Net is not found, info=#{connectNet}")
        end
      else
        # Generate/find wire
        case connectNet.type
        when :generate
          if connectNet.concatenation then
            bit_width = startPort.map{|e| e.bitWidth}.sum
            new_wire = Wire.new(startPort.get(0), BitRangeDefinition.new(NumberConstant.new(bit_width-1), :":", NumberConstant.new(0)))
            net = WireArray.new(new_wire, &connectNet.nameGenerator)
          else
            net = WireArray.new(startPort, &connectNet.nameGenerator)
          end
          unless net.all_nil?() then
            @topModule.add(net) unless modulePortExist
          else
            errorMessage("Net can not be generated, info=#{connectNet}")
          end

        when :find 
          if connectNet.concatenation then
            net = WireArray.new(findNet(startPort.get(0), &connectNet.nameGenerator))
          else
            net = WireArray.new(findNet(startPort, &connectNet.nameGenerator))
          end
          if net.all_nil?() then
            errorMessage("Net is not found, info=#{connectNet}")
          end

        when :set
          if startPort then
            net = [connectNet.expression] * startPort.length
          else
            net = [connectNet.expression]
          end

        when :leave_open
          startPort.each{|port| port.setLeaveOpen}
          return

        when :set_all_bit
          value = connectNet.expression
          if value == 0 || value == 1 then
            set_fix_value_to_instance_port(startPort, value)
          else
            errorMessage("Argument must be 0 or 1, info=#{connectNet}")
          end
          return

        else
          errorMessage("wrong Net, info=#{connectNet}")
        end

        # Connect to start point
        if startPoint then
          if startPoint.objectType == InstancePortArray
            if connectNet.concatenation then
              index = startPort.map{|e| e.bitWidth}.sum
              startPort.each do |port|
                # change_expression is not supported
                expr = VariableReference.new(net.get(0).name)
                expr.add(BitSelector.new(NumberConstant.new(index-1), :":", NumberConstant.new(index-port.bitWidth)))
                port.add(expr)
                index -= port.bitWidth
              end
            else
              # Generate expression and connect to InstancePort
              expr = ExpressionArray.new(net, startPort, &startPoint.expressionGenerator)
              startPort.connect(expr)
            end
          elsif startPoint.objectType == ModulePortArray
            if connectNet.concatenation then
              # Add assign statements for concatenated net on ModulePort
              index = startPort.map{|e| e.bitWidth}.sum
              startPort.each do |port|
                if port.direction == :input then
                  lhs = LhsVariable.new(net.get(0).name)
                  lhs.add(LhsBitSelector.new(NumberConstant.new(index-1), :":", NumberConstant.new(index-port.bitWidth)))
                  expr = VariableReference.new(port.name)
                  cass = ContinuousAssignment.new(lhs, expr)
                  @topModule.add(css)
                elsif port.direction == :output then
                  lhs = LhsVariable.new(port.name)
                  expr = VariableReference.new(net.get(0).name)
                  expr.add(BitSelector.new(NumberConstant.new(index-1), :":", NumberConstant.new(index-port.bitWidth)))
                  cass = ContinuousAssignment.new(lhs, expr)
                  @topModule.add(css)
                else
                  errorMessage("inout port cannot be concatenated, info=#{startPort}")
                end
                index -= port.bitWidth
              end
            else
              # Only verify names for ModulePort
              startPort.connect(net)
            end
          end
        end

      end

      # Supports multiple end points

      endPointList.each do |endPoint|
        if endPoint.objectType == InstancePortArray then
          # Find instance
          endInst = @topModule.findInstanceByName(endPoint.instanceName)

          unless endInst then
            errorMessage("instance not found at End-Point, info=#{endPoint}")
          end

          # Find/generate InstancePort
          case endPoint.type
          when :find
            # Handle InstanceArray
            if endInst.is_a?(Array) then
              endInst = InstanceArray.new(endInst)
            end

            if endPoint.findPattern then
              endPort = InstancePortArray.new(endInst.findPortByName(endPoint.findPattern))
            else
              endPort = InstancePortArray.new(endInst.findPortByName(net, &endPoint.nameGenerator))
            end

            if endPort.all_nil?() then
              errorMessage("port not found at End-Point, info=#{endPoint}")
            end

          when :generate
            # Handle InstanceArray
            if endInst.is_a?(Array) then
              #errorMessage("only 1 instance can be specified when generate, info=#{endPoint}")
              endInstList = endInst
            else
              endInstList = [endInst]
            end

            endPortList = []

            endInstList.each do |endInst|
              if startPoint then
                # Generate endPort using startPort properties, while taking the name from net
                if connectNet.concatenation then
                  # For concatenation, use bit width from net
                  endPortArray = InstancePortArray.new(InstancePort.new(startPort.get(0).name, net.get(0).bitRange, startPort.get(0).direction))
                else
                  endPortArray = InstancePortArray.new(startPort) 
                end
                endPortArray.setNameByNetArray(net, &endPoint.nameGenerator)
                if endPoint.option == :opposite_direction then
                  endPortArray.changeDirection()
                elsif endPoint.option
                  errorMessage("wrong option '#{endPoint.option}' of instance port generation, info=#{endPoint}")
                end

                vmod = endInst.moduleRef
                if !vmod || @module_port_auto_generation then
                  # Add ports to the instance only for newly generated modules or when auto-updating existing module definitions
                  endInst.add(endPortArray)
                  set_generate_module_flag(endInst)
                  # Reflect in module definition
                  if vmod  then
                    modPort = ModulePortArray.new(endPortArray)
                    vmod.add(modPort)
                  end
                elsif vmod
                  errorMessage("can not change instance port of instance '#{endInst.name} (module #{vmod.name})', need set_module_port_auto_generation(true)")
                end

                # Collect generated InstancePorts for batch connection
                endPortArray.each {|port| endPortList.push(port)}

              else
                errorMessage("End-InstancePort generation needs Start-Port definition")
              end
            end
            # Create InstancePortArray for batch connection
            endPort = InstancePortArray.new(endPortList)

          else
            errorMessage("wrong End-Point, info=#{endPoint}")
          end

          # Generate expression and connect to InstancePort
          expr = ExpressionArray.new(net, endPort, &endPoint.expressionGenerator)
          # Connect to VHDL record type member
          if @topModule.file_type?(:vhdl) then
            if connectNet.findPattern.is_a?(String) then
              if record_member_name = (m = connectNet.findPattern.match(/\.(\w+)$/)) ? m[1] : nil then
                expr.addVhdlMemberArray(VhdlMemberArray.new(record_member_name))
              end
            elsif connectNet.findPattern.is_a?(Array) then
              if record_member_name = connectNet.findPattern.map{|net_name| net_name.is_a?(String) && (m = net_name.match(/\.(\w+)$/)) ? m[1] : nil} then
                expr.addVhdlMemberArray(VhdlMemberArray.new(record_member_name))
              end
            end
          end
          endPort.connect(expr)

        elsif endPoint.objectType == ModulePortArray then
          # Find/generate ModulePort
          case endPoint.type
          when :find
            endPort = ModulePortArray.new(@topModule.findPortByName(net, &endPoint.nameGenerator))

          when :generate
            if startPoint then
              # Generate endPort using startPort properties, while taking the name from net
              if connectNet.concatenation then
                # For concatenation, use bit width from net
                endPort = ModulePortArray.new(ModulePort.new(startPort.get(0).name, net.get(0).bitRange, startPort.get(0).direction))
              else
                endPort = ModulePortArray.new(startPort) 
              end
              endPort.setNameByNetArray(net, &endPoint.nameGenerator)
              @topModule.add(endPort)
            else
              errorMessage("End-ModulePort generation needs Start-Port definition")
            end

          else
            errorMessage("wrong End-Point, info=#{endPoint}")
          end

          if endPort.all_nil?() then
            errorMessage("module port is not found at End-Point, info=#{endPoint}")
          end

          # Connect net (name check only)
          endPort.connect(net)

        else
          errorMessage("wrong End-Point, info=#{endPoint}")
        end
      end
    end

    def errorMessage(msg)
      raise VerilogImplementationError.new("#{self.class}.generate(): "+msg)
    end

    def fix_open_input_instance_port(instName, findPattern=/.*/, fixValue=0)
      if instList = @topModule.findInstanceByName(instName) then
        if instList.is_a?(Instance) then
          instList = [instList]
        end
        if instList then
          instList.each do |inst|
            if portList = inst.findOpenInputPort(findPattern) then
              set_fix_value_to_instance_port(portList, fixValue)
            end
          end
        end
      else
        raise VerilogImplementationError.new("#{self.class}.fix_open_input_instance_port(): instance is not found: #{instName}")
      end
    end


    def set_fix_value_to_instance_port(portList, fixValue=0)
      portList.each do |port|
        bitWidth = port.bitWidth
        if @topModule.file_type?(:vhdl) then
          if bitWidth == 1 then
            #expr = FunctionCall.new("std_logic", NumberConstant.new(VhdlToken.new("'#{fixValue}'")))
            expr = NumberConstant.new(VhdlToken.new("'#{fixValue}'"))
          else 
            #expr = FunctionCall.new("std_logic_vector", NumberConstant.new(VhdlToken.new("\"%0#{bitWidth}b\"" % fixValue)))
            expr = NumberConstant.new(VhdlToken.new("\"%0#{bitWidth}b\"" % fixValue))
          end
        else
          if fixValue == 0 then
            valueString = "#{bitWidth}'b0"
          elsif fixValue == 1 then
            valueString = "#{bitWidth}'b1"
          else
            valueString = "#{bitWidth}'d#{fixValue}"
          end
          expr = NumberConstant.new(VerilogToken.new(valueString))
        end
        port.add(expr)
      end
    end


    def generateParen(signal)
      if signal.is_a?(BinaryOp) || signal.is_a?(UnaryOp) || signal.is_a?(ConditionalOp) then
        return Parenthesis.new(signal)
      else
        return signal
      end
    end

    def op_AND
      if RtlFile.write_format == :vhdl then
        :and
      else
        :"&"
      end
    end

    def op_OR
      if RtlFile.write_format == :vhdl then
        :or
      else
        :"|"
      end
    end

    def op_NOT
      if RtlFile.write_format == :vhdl then
        :not
      else
        :"~"
      end
    end

    def generateMultiplexerObject(op, condClauseList)
      if op == :cond_op then
        if RtlFile.write_format == :vhdl then
          #op = :and_or
        end
      end

      if op == :cond_op || op == :and_or then
        (enableSignal, inputSignal) = condClauseList.first
        enableSignal = verilog_expression(enableSignal) if enableSignal.is_a?(String) 
        enableWidth = enableSignal.bitWidth(@topModule.evalEnv())
        inputSignal = verilog_expression(inputSignal) if inputSignal.is_a?(String) 
        inputWidth = inputSignal.bitWidth(@topModule.evalEnv())
      else
        inputSignal = condClauseList.first
        inputSignal = verilog_expression(inputSignal) if inputSignal.is_a?(String) 
        inputWidth = inputSignal.bitWidth(@topModule.evalEnv())
      end

      if condClauseList.length == 1 then
        if op == :and_or then
          if enableWidth != inputWidth then
            mult = (inputWidth/enableWidth).round
            enableSignal = BitConcatenation.new(RepeatedBitConcatenationElement.new(NumberConstant.new(mult, :integer), enableSignal))
          end
          return BinaryOp.new(op_AND, generateParen(enableSignal), generateParen(inputSignal))
        else
          return inputSignal
        end
      else
        rest = generateMultiplexerObject(op, condClauseList[1..-1])
        restWidth = rest.bitWidth(@topModule.evalEnv())

        if inputWidth == restWidth then
          case op
          when :cond_op
            if RtlFile.write_format == :verilog then
              return ConditionalOp.new(generateParen(enableSignal), generateParen(inputSignal), generateParen(rest))
            else
              return ConditionalOp.new(enableSignal, inputSignal, rest)
            end

          when :and_or
            if enableWidth != inputWidth then
              mult = (inputWidth/enableWidth).round
              enableSignal = BitConcatenation.new(RepeatedBitConcatenationElement.new(NumberConstant.new(mult, :integer), enableSignal))
            end
            return BinaryOp.new(op_OR, generateParen(BinaryOp.new(op_AND, generateParen(enableSignal), generateParen(inputSignal))), generateParen(rest))

          when :or
            return BinaryOp.new(op_OR, generateParen(inputSignal), generateParen(rest))
          end
        else
          raise VerilogImplementationError.new("#{self.class}.generate_multiplexer(): bit width mismatch : #{inputSignal}(#{inputSignalWidth}), #{rest}(#{restWidth})")
        end
      end
    end

    def generate_multiplexer(outputSignal, condClauseList, option=:and_or)
      if outputSignal.is_a?(String) then
        lhs = LhsExpression.convert(verilog_expression(outputSignal))
      elsif outputSignal.is_a?(LhsExpression) then
        lhs = outputSignal
      elsif outputSignal.is_a?(Expression) then
        lhs = LhsExpression.convert(outputSignal)
      else
        raise VerilogImplementationError.new("#{self.class}.generate_multiplexer(): output signal type error: #{outputSignal.class}")
      end

      if condClauseList.is_a?(Array) then
        assign = ContinuousAssignment.new(lhs, generateMultiplexerObject(option, condClauseList))
        @topModule.add(assign)
      else
        raise VerilogImplementationError.new("#{self.class}.generate_multiplexer(): enable and input signal must be Array : #{condClauseList.class}")
      end

      rescue => e
        printError(e)
    end

    def generate_demultiplexer(inputSignalName, condClauseList)
      if inputSignalName.is_a?(String) then
        inputSignal = verilog_expression(inputSignalName)
      elsif inputSignalName.is_a?(Expression) then
        inputSignal = inputSignalName
      else
        raise VerilogImplementationError.new("#{self.class}.generate_demultiplexer(): input signal type error: #{inputSignalName.class}")
      end

      if condClauseList.is_a?(Array) then
        condClauseList.each do |clause|
          if clause.is_a?(Array) && clause.length >= 2 then
            if clause[0].is_a?(String) then
              selectSignal = verilog_expression(clause[0])
            elsif clause[0].is_a?(Expression) then
              selectSignal = clause[0]
            else
              raise VerilogImplementationError.new("#{self.class}.generate_demultiplexer(): first element must be String or Verilog Expression: #{clause}")
            end
            if clause[1].is_a?(String) then
              outputSignal = LhsExpression.convert(verilog_expression(clause[1]))
            elsif clause[1].is_a?(Expression) then
              outputSignal = LhsExpression.convert(clause[1])
            elsif clause[1].is_a?(LhsExpression) then
              outputSignal = clause[1]
            else
              raise VerilogImplementationError.new("#{self.class}.generate_demultiplexer(): first element must be String or Verilog Expression or LhsExpression: #{clause}")
            end
            unselectLevel = 0
            if clause.length == 3 then
              if clause[2].is_a?(Integer) then
                unselectLevel = clause[2]
              else
                raise VerilogImplementationError.new("#{self.class}.generate_demultiplexer(): third element must be integer: #{clause}")
              end
            end
            inputWidth = inputSignal.bitWidth(@topModule.evalEnv())
            selectWidth = selectSignal.bitWidth(@topModule.evalEnv())
            if selectWidth != inputWidth then
              mult = (inputWidth/selectWidth).round
              selectSignal = BitConcatenation.new(RepeatedBitConcatenationElement.new(NumberConstant.new(mult, :integer), selectSignal))
            end
            if unselectLevel == 0 then
              logic = BinaryOp.new(op_AND, generateParen(selectSignal), generateParen(inputSignal))
            else
              logic = BinaryOp.new(op_OR, UnaryOp.new(op_NOT, generateParen(selectSignal)), generateParen(inputSignal))
            end
            assign = ContinuousAssignment.new(outputSignal, logic)
            @topModule.add(assign)
          else
            raise VerilogImplementationError.new("#{self.class}.generate_demultiplexer(): element type must be Array: #{clause}")
          end

        end
      else
        raise VerilogImplementationError.new("#{self.class}.generate_demultiplexer(): select and output signal must be Array : #{condClauseList.class}")
      end

      rescue => e
        printError(e)
    end

    def merge_verilog_string(hdl)
      @topModule.add(read_verilog_string(hdl))
    end


    def findAllOpenInstancePort(portFindPattern)
      instPortListByName = {}

      if instList = @topModule.findInstanceByName(/.*/) then
        instList.each do |inst|
          if portList = inst.findOpenPortByName(portFindPattern) then
            portList.each do |port|
              instPortList = instPortListByName[port.name] || []
              instPortList.push(port)
              instPortListByName[port.name] = instPortList
            end
          end
        end
      end

      return instPortListByName
    end


    def connect_same_name_instance_ports(portFindPattern=/.*/, netNameGenerator=nil)
      instPortListByName = findAllOpenInstancePort(portFindPattern)

      instPortListByName.each do |netName, portList|
        if netNameGenerator.is_a?(Proc) then
          netName = netNameGenerator.call(netName) 
          unless netName.is_a?(String) then
            printError "netNameGenerator(String) must return String, but #{netName.class}"
            return
          end
        end
        if portList.length >= 2 || portList.length == 1 && @topModule.findVariableByName(netName) then
  		    if !@topModule.findPortByName(netName) && !@topModule.findVariableByName(netName) then
  		      @topModule.add(Wire.new(netName, portList.first.bitRange))
  		    end
          output_exist = false
          portList.each do |port|
            if port.direction == :input then
              expression = VariableReference.new(netName)
            else
              expression = LhsVariable.new(netName)
              output_exist = true
            end
            port.add(expression)
          end
          if portList.length >= 2 && !output_exist && !@topModule.findPortByName(netName) then
              @topModule.add(ModulePort.new(netName, portList.first.bitRange, :input))
          end
        end
      end
    end


    def connect_open_instance_ports_to_module_ports(portFindPattern=/.*/, netNameGenerator=nil)
      instPortListByName = findAllOpenInstancePort(portFindPattern)

      instPortListByName.each do |netName, portList|
        if netNameGenerator.is_a?(Proc) then
          netName = netNameGenerator.call(netName) 
          unless netName.is_a?(String) then
            printError "netNameGenerator(String) must return String, but #{netName.class}"
            return
          end
        end
        if portList.length >= 1 then
          bitRange = nil
          direction = :input
          portList.each do |port|
            if port.direction == :input then
              expression = VariableReference.new(netName)
            else
              direction = port.direction
              expression = LhsVariable.new(netName)
            end
            bitRange ||= port.bitRange if port.bitRange
            port.add(expression)
          end
          unless @topModule.findPortByName(netName) then
            @topModule.add(ModulePort.new(netName, bitRange, direction))
          end
        end
      end
    end


    def topModule
      @topModule
    end

    def set_generate_module_flag(inst)
      @generate_instance ||= {}
      @generate_instance[inst.name] = inst
    end

    def generate_module
      if @generate_instance then
        @generate_instance.each do |instName, inst| 
          unless vmod = inst.moduleRef then
            modName = inst.moduleName || inst.name
            vmod = inst.createVerilogModule(modName)
          end
          @generate_module_hash ||= {}
          @generate_module_hash[vmod.name] = vmod
        end
        @generate_instance = nil
      end

      rescue => e
        printError(e)
    end

    def link
      @topModule.link
    end

    def check_design
      @topModule.build
      @topModule.connect
      @topModule.check

      rescue => e
        printError(e)
    end

    def write_generated_module()
      RtlFile.write(@topModule)
      if @generate_module_hash then
        @generate_module_hash.each do |modName, vmod| 
          RtlFile.write(vmod) if vmod
        end
      end
    end

  end


  # Used as constant identifiers
  class Multiplexer
  end

  class OutputMux
  end

  class InputDemux
  end

  class Merge
  end
end
