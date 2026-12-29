# Copyright (c) 2017-2026 Junichiro Minamitani
# Supported by Verification Technology Inc.

module VRtlComposer
  class HierarchicalThroughPort < HierarchicalOperation

    def initialize(moduleName)
      super(moduleName)
      @portDirection = :output
      @portNameGenerator = Proc.new{|net| "#{net.name}_port"}
    end


    def set_hierarchical_instance(hierInstList)
      @hierarchical_instance = hierInstList
    end

    def hierarchical_instance
      @hierarchical_instance
    end

    #c Currently unused because unique names are now assigned automatically
    def set_port_name_generator(&generator)
      @portNameGenerator = generator
    end

    def set_port_direction(dir)
      @portDirection = dir
    end

    # Generate a unique port name within the module
    #c If there is no conflict, reuse the original name

    def createNewPortName(vmodule, port)
      if port.is_a?(String) then
        basename = port
      elsif port.is_a?(VerilogObject) then
        basename = port.name
      end

      temp = "_copy"
      if m = basename.match(/^(net_)?(\w+)_copy(\d+)$/) then
        d = m[3].to_i
        basename = m[2]
        newPortName = "#{basename}#{temp}#{d}"
        d += 1
      else
        d = 1
        newPortName = basename
      end

      while vmodule.findVariableByName(newPortName) do
        newPortName = "#{basename}#{temp}#{d}"
        d += 1
      end 

      newPortName
    end

    # Generate a unique net name within the module
    #c Always prefixes the name with net_

    def createNewNetName(vmodule, net)
      if net.is_a?(String) then
        basename = net
      elsif net.is_a?(VerilogObject) then
        basename = net.name
      end

      if m = basename.match(/^(net_)?(\w+)_copy(\d+)$/) then
        d = m[3].to_i
        basename = m[2]
      else
        d = 1
      end

      begin
        newNetName = "net_#{basename}_copy#{d}"
        d += 1
      end while vmodule.findVariableByName(newNetName)

      newNetName
    end

    def generateTypeConversionNet(net, record_member)
      (vref, bit_width) = generateVariableReference(@topModule, net, record_member)
      unless vref.is_a?(VariableReference) then
        new_net_name = createNewNetName(@topModule, "#{net.name}#{record_member}".gsub(".","_"))
        if bit_width > 1 then
          new_net_wire = Wire.new(new_net_name, BitRangeDefinition.new(NumberConstant.new(bit_width-1), :":", NumberConstant.new(0)))
        else
          new_net_wire = Wire.new(new_net_name)
        end
        @topModule.add(new_net_wire)
        assign = ContinuousAssignment.new
        assign.add(LhsVariable.new(new_net_name))
        assign.add(vref)
        @topModule.add(assign)
        VariableReference.new(new_net_name)
      else
        vref
      end
    end

    def typeConversionInTopModule
      if @topModule.file_type?(:vhdl) then
        find_pattern = @origin_net_findPattern.map{|e| e.sub(/\.\w+$/,"")}
        vhdl_record_member = @origin_net_findPattern.map{|e| if m = e.match(/\.\w+$/) then m[0] else nil end }
        net_list = @topModule.findNetByName(find_pattern)
        if net_list && !net_list.include?(nil) then
          result = []
          net_list.each_with_index do |net, i|
            vref = generateTypeConversionNet(net, vhdl_record_member[i])
            result.push(vref.name)
          end
          result
        else
          raise VerilogImplementationError.new("#{self.class}.#{__method__}: net #{@origin_net_findPattern} is not found in module '#{@topModule.name}'")
        end
      else
        @origin_net_findPattern
      end
    end

    def generateVariableReference(vmodule, net, record_member)
      net_name = "#{net.name}#{record_member}"
      bit_width = nil

      if net.vhdlDefinedType then

        if net.is_a?(ModulePort) && net.direction == :output then
          # For a VHDL output port, create a copy signal and connect to it instead
          new_net_name = createNewNetName(vmodule, net)

          vmodule.connect
          if connection = vmodule.findConnectionByName(net.name) then
            connection.connectList.each do |vref|
              unless vref.is_a?(ModulePort) then
                vref.setName(new_net_name)
              end
            end

            new_net = VhdlSignal.new(net)
            new_net.setName(new_net_name)
            vmodule.add(new_net)

            assign = ContinuousAssignment.new
            assign.add(LhsVariable.new(net.name))
            assign.add(VariableReference.new(new_net.name))
            vmodule.add(assign)

            net = new_net
            net_name = "#{net.name}#{record_member}"
          else
            raise VerilogImplementationError.new("#{self.class}.#{__method__}(): connection not found #{net.name} in #{vmodule.name}")
          end
        end

        vhdl_type_conversion = lambda{|net_type, subtype_specifier|
          subtype_specifier = subtype_specifier.vhdlDefinedType

          if subtype_specifier.instance_of?(VhdlStdLogic) then
            bit_width = 1
            VariableReference.new(net_name)
          elsif subtype_specifier.instance_of?(VhdlStdLogicVector) then
            bit_width = net_type.bitWidth(vmodule.evalEnv)
            VariableReference.new(net_name)
          elsif subtype_specifier.instance_of?(VhdlBit) then
            bit_width = 1
            FunctionCall.new("to_std_logic", VariableReference.new(net_name))
          elsif subtype_specifier.instance_of?(VhdlBitVector) then
            bit_width = net_type.bitWidth(vmodule.evalEnv)
            FunctionCall.new("to_std_logic_vector", VariableReference.new(net_name))
          elsif subtype_specifier.instance_of?(VhdlIntegerClass) then
            vmodule.addIeeePackage("std_logic_arith")
            if bitRange = net_type.valueRange  then
              left = bitRange.leftSide.eval(vmodule.evalEnv).abs
              right = bitRange.rightSide.eval(vmodule.evalEnv).abs
              bit_width = [left, right].max.bit_length
            else
              bit_width = net_type.bitWidth(vmodule.evalEnv)
            end
            FunctionCall.new("conv_std_logic_vector", VariableReference.new(net_name), NumberConstant.new(bit_width))
          elsif subtype_specifier.is_a?(VhdlType) then
            if subtype_specifier.enumType? then
              if subtype_specifier.name.casecmp?("boolean") then
                bit_width = 1
                ConditionalOp.new(VariableReference.new(net_name), NumberConstant.new(VhdlToken.new("'1'")), NumberConstant.new(VhdlToken.new("'0'")))
              else
                vmodule.addIeeePackage("std_logic_arith")
                vhdl_attr_arg = VhdlAttributeArgument.new(VariableReference.new(net_name))
                vhdl_attr = VhdlAttribute.new("pos", VariableReference.new(subtype_specifier.name), vhdl_attr_arg)
                bit_width = net_type.bitWidth(vmodule.evalEnv)
                FunctionCall.new("conv_std_logic_vector", vhdl_attr, NumberConstant.new(bit_width))
              end
            elsif subtype_specifier.recordType?
              record_entry_type = subtype_specifier.getMember(record_member.sub(".",""))
              vhdl_type_conversion.call(record_entry_type, record_entry_type.vhdlDefinedType)
            elsif subtype_specifier.rangeType?
              vmodule.addIeeePackage("std_logic_arith")
              bit_width = subtype_specifier.bitWidth(vmodule.evalEnv)
              FunctionCall.new("conv_std_logic_vector", FunctionCall.new("integer", VariableReference.new(net_name)), NumberConstant.new(bit_width))
            else
              raise VerilogImplementationError.new("#{self.class}.#{__method__}(): unsupported net_type #{net.to_vhdl}")
            end
          elsif subtype_specifier.is_a?(VhdlSubtype) then
            vhdl_type_conversion.call(subtype_specifier, subtype_specifier.subTypeSpecifier)
          else
            VerilogImplementationError.new("#{self.class}.#{__method__}(): unsupported net_type #{net.to_vhdl}")
          end
        }
        vref = vhdl_type_conversion.call(net, net.vhdlDefinedType)
      else
        vref = VariableReference.new(net_name)
      end
      return vref, bit_width
    end

    #c Generate a ModulePort in the lowest-level module
    # Route the net to a ModulePort

    def generateModulePortFromNet(vmodule, netList, vhdl_record_member)
      setModify(vmodule)
      unless netList.is_a?(Array) then
        netList = [netList] 
      end
      modPortList = []
      netList.each_with_index do |net, i|
        net_name = "#{net.name}#{vhdl_record_member[i]}"
        port_name = net_name.gsub(".","_")
        if @portDirection == :output then
          # Always create a newly named port even if the net already has a port
          (vref, bit_width) = generateVariableReference(vmodule, net, vhdl_record_member[i])
          newPortName = createNewPortName(vmodule, port_name)
          if bit_width then
            if bit_width > 1 then
              modPort = ModulePort.new(newPortName, BitRangeDefinition.new(NumberConstant.new(bit_width-1), :":", NumberConstant.new(0)), @portDirection)
            else
              modPort = ModulePort.new(newPortName, @portDirection)
            end
          else
            modPort = ModulePort.new(newPortName, net.bitRange.dup, @portDirection)
          end

          if modPort.bitRange then
            modPort.bitRange.toConstant(vmodule.evalEnv)
          end
          vmodule.add(modPort)
          assign = ContinuousAssignment.new
          assign.add(LhsVariable.new(modPort.name))
          assign.add(vref)
          vmodule.add(assign)
          modPortList.push(modPort)
        elsif @portDirection == :input then
          # For input ports, generate an assign statement if the port name and net name differ
          if net.is_a?(Array) then
            modPort = ModulePort.new(port_name)
            if modPort.bitRange then
              modPort.bitRange.toConstant(vmodule.evalEnv)
            end
            modPort.add(@portDirection)
            vmodule.add(modPort)
            modPortList.push(modPort)
          end
        end
      end
      return modPortList
    end

    # Add an InstancePort corresponding to the ModulePort to the instance

    def generateInstancePort(inst, modPortList)
      instPortList = []
      modPortList.each do |modPort|
        unless instPort = inst.findPortByName(modPort.name) then
          instPort = InstancePort.new(modPort)
          inst.add(instPort)
        end
        instPortList.push(instPort)
      end
      return instPortList
    end


    #c Generate a ModulePort in the upper-level module and connect it to the InstancePort

    def generateModulePortFromInstPort(vmodule, instPortList)
      setModify(vmodule)
      if vmodule != @topModule then
          modPortList = []
          #c Intermediate hierarchy levels add a module port to punch through the signal
          instPortList.each do |instPort|
              # Module port name matches the instance port name
              newPortName = createNewPortName(vmodule, instPort)
              modPort = ModulePort.new(newPortName, instPort.bitRange, @portDirection)
              vmodule.add(modPort)
              modPortList.push(modPort)

              # Net name is prefixed with net_
              newNetName =  createNewNetName(vmodule, instPort)
              new_net = Wire.new(newNetName, instPort.bitRange)
              vmodule.add(new_net)

              # Add an assign statement since the module port name and net name differ
              assign = ContinuousAssignment.new

              if @portDirection == :output then
                instPort.add(LhsVariable.new(newNetName)) # TODO: verify change to LhsVariable
                assign.add(VariableReference.new(newNetName))
                assign.add(LhsVariable.new(newPortName))
              else
                assign.add(VariableReference.new(newPortName))
                assign.add(LhsVariable.new(newNetName))
                instPort.add(VariableReference.new(newNetName))
              end

              vmodule.add(assign)
          end
          return modPortList
      else
          #c Top-level module only returns the InstancePort list
          return instPortList
      end
    end

    #c Punch a net up from a lower hierarchy level (recursive)

    def generateThroughPort(vmodule, hierInstList, currentScope=nil)
      if currentScope then
        setModifiedInstance(currentScope.join("/"))
      else
        currentScope = []
      end
      if hierInstList.empty? then
        if vmodule.file_type?(:vhdl) then
          find_pattern = @origin_net_findPattern.map{|e| e.sub(/\.\w+$/,"")}
          vhdl_record_member = @origin_net_findPattern.map{|e| if m = e.match(/\.\w+$/) then m[0] else nil end }
        else
          find_pattern = @origin_net_findPattern
          vhdl_record_member = @origin_net_findPattern.is_a?(Array) ? @origin_net_findPattern.map{|e| nil} : []
        end
        if @portDirection == :output then
          net = vmodule.findNetByName(find_pattern)
          if net && !net.include?(nil) then
            modPortList = generateModulePortFromNet(vmodule, net, vhdl_record_member)
            return modPortList
          else
            raise VerilogImplementationError.new("#{self.class}.generateThroughPort(): net #{@origin_net_findPattern} is not found in module '#{vmodule.name}'")
          end
        elsif @portDirection == :input then
          modPortList = generateModulePortFromNet(vmodule, find_pattern, vhdl_record_member)
          return modPortList
        else
          raise VerilogImplementationError.new("#{self.class}.generateThroughPort(): wrong port direction = '#{@portDirection}'")
        end
      else
        instName = hierInstList.first
        if inst = vmodule.findInstanceByName(instName) then
          modPort = generateThroughPort(inst.moduleRef, hierInstList.rest, currentScope+[instName])
          modPortList = generateModulePortFromInstPort(vmodule, generateInstancePort(inst, modPort))
          return modPortList
        else
          raise VerilogImplementationError.new("#{self.class}.generateThroughPort(): instance '#{instName}' not found at module '#{vmodule.name}'")
        end
      end
    end

    #c Specify the lower-level net and execute hierarchical port punch-through

    def generate_through_port(hierInstList,findPattern)
      #c Set target hierarchy for punch-through
      if hierInstList.is_a?(String) then
        @hierarchical_instance = HierarchicalInstance.new(hierInstList)
      elsif hierInstList.is_a?(HierarchicalInstance) then
        @hierarchical_instance = hierInstList
      else
        raise VerilogImplementationError.new("generate_through_port(): wrong argument=#{hierInstList}")
      end
      #c Set target net to punch through
      @origin_net_findPattern = findPattern

      #c Execute net punch-through
      unless @hierarchical_instance.empty? then
        mod_port_list = generateThroughPort(@topModule, @hierarchical_instance)
      else
        @topModule.expandGenerateBlock
        @topModule.link
        mod_port_list = typeConversionInTopModule
      end
      return mod_port_list
    end

  end
end
