# Copyright (c) 2017-2026 Junichiro Minamitani
# Supported by Verification Technology Inc.

module VRtlComposer
  class Instance < VerilogObject
    include Groupable

    def initialize(modName, instName=nil)
      if modName.is_a?(String) then
        @moduleName = modName
      elsif (modName.is_a?(VerilogToken) || modName.is_a?(VhdlToken) ) && modName.match?(:identifier) then
        @moduleName = modName.value
      else
        add(modName)
      end
      add(instName) if instName
    end

    def addVerilogModule(e)
      @moduleRef = e
      @moduleName = e.name()
      @instancePortList = nil
      @instancePortByName = nil
      e.portList.each {|p| add(InstancePort.new(p))} if e.portList
    end

    def setModuleRef(e)
      if e.is_a?(String) then
        @moduleName = e
        @moduleRef = nil
      elsif e.is_a?(VerilogModule) then
        @moduleName = e.name
        @moduleRef = e
      else
        raise VerilogImplementationError.new("Instance.setModuleRef(#{e}) argument must be String or VerilogModule")
      end
    end

    def addInstancePort(e)
      @instancePortList ||= []
      @instancePortList.push(e)
      @instancePortByName ||= {}
      @instancePortByName[e.name] = e
      e.setParent(self)

      # For VHDL, also add the port to the component when adding an InstancePort
      get_vhdl_module = lambda {|vmod| 
        if vmod.is_a?(VerilogModule) then
          if vmod.file_type?(:vhdl) then
            vmod
          else
            nil
          end
        elsif vmod.is_a?(VerilogObject) && vmod.parent then
          get_vhdl_module(vmod.parent)
        else
          nil
        end
      }
      vhdl_module = get_vhdl_module.call(parent)
      if vhdl_module.is_a?(VerilogModule) then
        component = vhdl_module.findComponentByName(@moduleName)
        if component.is_a?(VhdlComponent) then
          component.add(ModulePort.new(e))
        end
      end
    end

    def removeInstancePort(e)
      @instancePortList.delete(e)
      @instancePortByName.delete(e.name)
    end

    def addInstancePortArray(array)
      array.each {|port| add(port)}
    end

    def portList
      @instancePortList
    end

    def findPortByName(n, &getPattern)
      findObjectByPattern("findPortByName", @instancePortByName, n, getPattern)
    end

    def findOpenPortByName(n, &getPattern)
      findObjectByPattern("findOpenPortByName", @instancePortByName, n, getPattern){|port| port.expression.nil? && !port.leaveOpen? && port.name}
    end

    def findInputPortByName(n, &getPattern)
      findObjectByPattern("findInputPortByName", @instancePortByName, n, getPattern){|port| port.direction == :input && port.name}
    end

    def findOpenInputPort(n, &getPattern)
      findObjectByPattern("findOpenInputPort", @instancePortByName, n, getPattern){|port| port.direction == :input && port.expression.nil? && !port.leaveOpen? && port.name}
    end

    def findOutputPortByName(n, &getPattern)
      findObjectByPattern("findOutputPortByName", @instancePortByName, n, getPattern){|port| port.direction == :output && port.name}
    end

    def addInstanceParameter(e)
      @instanceParameterList ||= []
      @instanceParameterList.push(e)
      @instanceParameterByName ||= {}
      @instanceParameterByName[e.name] = e
      e.setParent(self)
    end

    def removeInstanceParameter(e)
      @instanceParameterList.delete(e)
      @instanceParameterByName.delete(e.name)
    end

    def parameterList
      @instanceParameterList
    end

    def findParameterByName(n, &getPattern)
      findObjectByPattern("findParameterByName", @instanceParameterByName, n, getPattern)
    end

    def addAttribute(e)
      @attribute_list ||= []
      @attribute_list.push(e)
    end

    def to_s
      text = []
      if @attribute_list then
        text.push(tab("#{@attribute_list.map{|a| a.to_s}.join}"))
      end
      text.push(tab("#{@moduleName}"))
      if @instanceParameterList && @instanceParameterList.length > 0 then
        text.push(tab("#("))
        incIndentLevel
        @instanceParameterList.each {|p| text.push(tab("#{p},"))}
        text.push(text.pop.sub(/,$/,""))
        decIndentLevel
        text.push(tab(")"))
      end
      text.push(tab("#{@name} ("))
      text = joinLines(text)
      incIndentLevel
      @instancePortList && @instancePortList.each {|p| text.push(tab("#{p},"))}
      text.push(text.pop.sub(/,$/,""))
      decIndentLevel
      text.push(tab(")"))

      #return joinLines(text)
      return text
    end

    def to_vhdl
      text = []
      text.push(tab("#{@name} : #{vhdl(@vhdl_module_lib_type)}#{@moduleName}"))
      if @instanceParameterList && @instanceParameterList.length > 0 then
        incIndentLevel
        text.push(tab("generic map ("))
        incIndentLevel
        @instanceParameterList.each {|p| text.push(tab("#{vhdl(p)},"))}
        text.push(text.pop.sub(/,$/,""))
        decIndentLevel
        text.push(tab(")"))
        decIndentLevel
      end
      incIndentLevel
      text.push(tab("port map ("))
      incIndentLevel
      @instancePortList && @instancePortList.each {|p| text.push(tab("#{vhdl(p)},"))}
      text.push(text.pop.sub(/,$/,""))
      decIndentLevel
      text.push(tab(")"))
      decIndentLevel

      return text
    end

    def evalEnv
      @evalEnv
    end

    def setEvalEnv(env)
      @evalEnv = env
    end

    def moduleRef
      @moduleRef
    end

    def moduleName
      @moduleName
    end

    def setModuleName(n)
      @moduleName = n
    end

    def link
      @evalEnv = EvalEnvironment.new
      @evalEnv.setParent(self)

      # Link directly to VerilogModule even for VHDL (not VhdlComponent)
      if @moduleName then
        @moduleRef = VerilogModule.findModuleByName(@moduleName)
      end

      # In non-ANSI style, localparam may be used in module port bit-width definitions
      # Parameter arguments may propagate values to other parameters and localparams

      # First, set the parameter arguments
      parameterArgumentList.each {|arg| @evalEnv.add(arg)}

      # Next, handle defparam overrides
      if parent && (vmod = parent.getParentVerilogModule) then
        if paraHash = vmod.defparamByInstName(@name) then
          paraHash.each {|name,value| @evalEnv.setConstantValue(name, value)}
        end
      end

      # Register parameter definitions inside the module last (to support value propagation from arguments).
      # Variable definitions must also be added (referenced when retrieving bit widths), so call addVariable() unconditionally.
      # Next, register constant values; skip if a constant with the same name is already registered (the existing one has the overridden value).
      # Use findParameterByName() instead of parameterList() so that localparams are also recalculated.
      # Also register functions because localparam evaluation may call them.
      if @moduleRef && @moduleRef.file_type?(:verilog, :vhdl) then

        # Add function definitions
        if flist = @moduleRef.findVariableByName(/.*/) then
          flist.each do |func|
            @evalEnv.addVariable(func) if func.is_a?(FunctionBlock)
          end
        end

        if param_list = @moduleRef.findParameterByName(/.*/) then
          param_list.each do |para|
            # Register in variable table
            @evalEnv.addVariable(para)
            # Register only if not already in the constant value table
            unless @evalEnv.getConstantValueByName(para.name) then
              if para.expression.is_a?(VhdlMultipleValues) then
                if para.recordType? then
                  para.getRecordMemberList.each_with_index do |member, i|
                    para_name = "#{para.name}.#{member.name}"
                    unless @evalEnv.getConstantValueByName(para_name) then
                      para_expression = para.expression.getExpression(i)
                      @evalEnv.setConstantValue(para_name, para_expression.eval(@evalEnv))
                    end
                  end
                else
                  raise VerilogImplementationError.new("Instance.eachParameterValue(&blk) -- argument must by Proc object with 2 arguments")
                end
              else
                @evalEnv.setConstantValue(para.name, para.expression.eval(@evalEnv))
              end
            end
          end
        end
      end

      # Link the module's ModuleParameter to InstanceParameter for type checking in generic map
      if @moduleRef && @moduleRef.file_type?(:verilog, :vhdl) && @instanceParameterList then
        @instanceParameterList.each do |instParam|
          if modParam = @moduleRef.findParameterByName(instParam.name) then
            instParam.add(modParam)
          else
            raise VerilogImplementationError.new("Instance.link(): parameter '#{instParam.name}' is not defined in module '#{@moduleName}'")
          end
        end
      end

      if @instancePortList then
        if @moduleRef then
          # Bind positional (unnamed) ports
          modulePortList = @moduleRef.portList
          if modulePortList && modulePortList.length >= @instancePortList.length then
            instPort = @instancePortList[0]

            namedPort = instPort.name

            @instancePortList.length.times do |n|
              instPort = @instancePortList[n]
              modPort = modulePortList[n]

              if namedPort then
                unless instPort.name then
                  printWarning "Mixture of named port and unnamed port in instance '#{@name}'"
                end
              else
                if instPort.name then
                  printWarning "Mixture of named port and unnamed port in instance '#{@name}'"
                else
                  instPort.add(modPort.name)
                end
              end
            end
          end
        end
        @instancePortList.each {|port| port.link(@evalEnv)}
      end
    end

    ## List of instance parameters

    def parameterArgumentList
      list = []
      if @instanceParameterList then
        @instanceParameterList.length.times do |i|
          begin
            instParam = @instanceParameterList[i]
            if !instParam.name && @moduleRef && @moduleRef.parameterList then
              modParam = @moduleRef.parameterList[i]
              instParam.add(modParam.name)
            end
            list.push(ParameterArgument.new(instParam.name, instParam.expression.eval(parent.evalEnv)))

          rescue VerilogNotConstantExpression => x
            printError("unsupported constant calculation: '#{instParam.expression}' at line #{instParam.sourceLineNumber} in file '#{instParam.sourceFileName}")
          end
        end
      end
      return list
    end

    ## eachParameterValue includes all parameters inside the module (including localparam), using the linked evalEnv

    def eachParameterValue(&blk)
      if blk.is_a?(Proc) && blk.arity == 2 then
        @evalEnv.eachConstantValue{|name,value| blk.call(name,value)}
      else
        raise VerilogImplementationError.new("Instance.eachParameterValue(&blk) -- argument must by Proc object with 2 arguments")
      end
    end

    def expand(env)
      newobj = Instance.new(@moduleName, @name)
      newobj.setSourceFileName(sourceFileName)
      newobj.setSourceLineNumber(sourceLineNumber)

      if @instanceParameterList then
        @instanceParameterList.each {|parameter| newobj.add(parameter.expand(env))}
      end
      if parent && (vmod = parent.getParentVerilogModule) then
        if paraHash = vmod.defparamByInstName(@name) then
          paraHash.each {|name,expr| newobj.add(InstanceParameter.new(name,expr))}
          printError "Instance '#{@name}' have defparam, cannot handle defparam"
        end
      end
      if @instancePortList then
        @instancePortList.each {|port| newobj.add(port.expand(env))}
      end

      return [newobj]
    end

    def makeConnection(topmodule=nil)
      topmodule ||= parent
      if @instanceParameterList then
        @instanceParameterList.each {|parameter| parameter.makeConnection(topmodule)}
      end
      if @instancePortList then
        @instancePortList.each {|port| port.makeConnection(topmodule)}
      end
    end

    def check
      if @moduleRef then
        modulePortList = @moduleRef.portList
        if modulePortList && @instancePortList then
          if modulePortList.length !=  @instancePortList.length then
            printWarning "Number of ports are not equal in instance '#{@name}'and module '#{@moduleName}', instance ports=#{@instancePortList.length}, module ports=#{modulePortList.length}"
          end
        elsif  modulePortList || @instancePortList then
          printWarning "Number of ports are not equal in instance '#{@name}'and module '#{@moduleName}'"
        end
      else
        printWarning "Instance '#{@name}', module '#{@moduleName}' definition is not found, so assumes all ports are input"
      end
      if @instancePortList then
        @instancePortList.each do |port|
          unless port.leaveOpen? then
            if port.expression then
              if @moduleRef && !port.expression.is_a?(VhdlMultipleValues) then
                port_bitwidth = port.bitWidth(evalEnv)
                expr_bitwidth = port.expression.bitWidth(parent.evalEnv)
                if port_bitwidth != expr_bitwidth then
                  printWarning "Instance '#{@name}' port '#{port.name}' bit width mismatch, port=#{port_bitwidth}, connection=#{expr_bitwidth}"
                end
              end
            else
              printWarning "Instance '#{@name}' port '#{port.name}' connection open"
            end
          else
            if port.expression then
              printWarning "Instance '#{@name}' port '#{port.name}' must leave open, but have connection"
            end
          end
        end
      end
    end

    def propergateGroup(group)
      if @instancePortList then
        @instancePortList.each {|port| port.propergateGroup(group)}
      end
      if @instanceParameterList then
        @instanceParameterList.each {|parameter| parameter.propergateGroup(group)}
      end
    end

    def createVerilogModule(moduleName=nil)
      moduleName ||= @name
      vmod = VerilogModule.new(moduleName)

      if @instanceParameterList then
        @instanceParameterList.each {|parameter| vmod.add(ModuleParameter.new(parameter.name, parameter.expression))}
      end
      if @instancePortList then
        @instancePortList.each {|port| vmod.add(ModulePort.new(port))}
      end

      @moduleName = moduleName
      @moduleRef = vmod

      link

      return vmod
    end

    def length
      1
    end

    def get(i)
      self
    end

    def duplicate
      newobj = Instance.new(@moduleName.dup, @name.dup)
      #newobj.setModuleRef(@moduleRef) if @moduleRef  # Do not copy moduleRef since it is populated during link
      @instancePortList.each{|iport| newobj.add(iport.duplicate)} if @instancePortList
      @instanceParameterList.each{|ipara| newobj.add(ipara.duplicate)} if @instanceParameterList
      @attribute_list.each{|attr| newobj.add(attr.dup)} if @attribute_list
      newobj.add(@vhdl_module_lib_type.dup) if @vhdl_module_lib_type
      return newobj
    end


    # VHDL support

    def addVhdlModuleLibType(e)
      @vhdl_module_lib_type = e
    end

    def entity?
      @vhdl_module_lib_type && @vhdl_module_lib_type.entity?
    end

    def component_declared_in_package?
      parentModule = parent
      while parentModule && !parentModule.is_a?(VerilogModule) do
        parentModule = parentModule.parent
      end
      if parentModule.is_a?(VerilogModule) && parentModule.file_type?(:vhdl) && comp = parentModule.findComponentByName(@moduleName) then
        comp.definedInPackage?
      else
        nil
      end
    end

  end
end
