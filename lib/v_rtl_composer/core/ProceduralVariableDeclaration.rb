# Copyright (c) 2017-2026 Junichiro Minamitani
# Supported by Verification Technology Inc.

module VRtlComposer
  module ProceduralVariableDeclaration

    def evalEnv
      unless @evalEnv
        @evalEnv = EvalEnvironment.new
        @evalEnv.setParent(self)
      end
      @evalEnv
    end

    def addVariable(e)
      evalEnv.addVariable(e)
    end

    def removeVariable(e)
      evalEnv.removeVariable(e)
    end

    def addLocalParam(e)
      addStatement(e)
      addVariable(e)
      #setConstantValue(e.name,e.expression.eval(evalEnv))
    end

    def addParameter(e)
      addStatement(e)
      addVariable(e)
    end

    def removeLocalParam(e)
      removeStatement(e)
      removeVariable(e)
      #removeConstantValueByName(e.name)
    end

    def removeParameter(e)
      removeStatement(e)
      removeVariable(e)
    end

    def addReg(e)
      vmod = getParentVerilogModule
      if vmod && port = findPortByName(e.name) then
        # For non-ANSI style, only attach attributes to the port
        port.add(:reg)
        port.add(:signed) if e.signed
      else
        addStatement(e)
        addVariable(e)
      end
    end

    def removeReg(e)
      removeStatement(e)
      removeVariable(e)
    end

    def addLogic(e)
      vmod = getParentVerilogModule
      if vmod && port = findPortByName(e.name) then
        # For non-ANSI style, only attach attributes to the port
        port.add(:logic)
        port.add(:signed) if e.signed
      else
        addStatement(e)
        addVariable(e)
      end
    end

    def removeLogic(e)
      removeStatement(e)
      removeVariable(e)
    end

    def addIntegerDeclaration(e)
      addStatement(e)
      addVariable(e)
    end

    def removeIntegerDeclaration(e)
      removeStatement(e)
      removeVariable(e)
    end

    def addVhdlSignal(e)
      addLogic(e)
    end

    def removeVhdlSignal(e)
      removeLogic(e)
    end

    def addVhdlVariable(e)
      addLogic(e)
    end

    def removeVhdlVariable(e)
      removeLogic(e)
    end

    def addVhdlConstant(e)
      addParameter(e)
    end

    def removeVhdlConstant(e)
      removeParameter(e)
    end


    def addVhdlType(e)
      addStatement(e)
      if e.enumType? then
        addEnumConstant(e)
      end
      registerVhdlType(e)
    end

    def removeVhdlType(e)
      removeStatement(e)
    end

    def addVhdlSubtype(e)
      addStatement(e)
      registerVhdlType(e)
    end

    def removeVhdlSubtype(e)
      removeStatement(e)
    end

    def registerVhdlType(e)
      # dummy method
      printError("local type declaration is not supported yet. type '#{e.name}' at line #{e.sourceLineNumber} in file '#{e.sourceFileName}'")
    end

    def addEnumConstant(e)
      e.enumValueList.each do |key,value| 
        addVariable(Parameter.new(key, NumberConstant.new(value,:integer)))
        setConstantValue(key, value)
      end
    end



    def findVariableByName(v, getPattern=nil, &getObjName)
      evalEnv.findVariableByName(v, getPattern, &getObjName) || @parent && @parent.findVariableByName(v, getPattern, &getObjName)
    end

    def findNetByName(v, &getPattern)
      findVariableByName(v, getPattern)
    end

    def findWireByName(v, &getPattern)
      findVariableByName(v, getPattern){|vdec| vdec.instance_of?(Wire) && vdec.name}
    end

    def findRegByName(v, &getPattern)
      findVariableByName(v, getPattern){|vdec| vdec.instance_of?(Reg) && vdec.name}
    end

    def findParameterByName(v, &getPattern)
      findVariableByName(v, getPattern){|vdec| (vdec.is_a?(ModuleParameter) || vdec.is_a?(Parameter)) && vdec.name}
    end

    def addParameterArgument(a)
      evalEnv.addParameterArgument(a)
    end

    def removeParameterArgument(a)
      evalEnv.removeParameterArgument(a)
    end

    ## Set parameter value directly without propagating to other parameters

    def setConstantValue(n,e)
      evalEnv.setConstantValue(n,e)
    end

    def getConstantValueByName(n)
      evalEnv.getConstantValueByName(n)
    end

    def removeConstantValueByName(n)
      evalEnv.removeConstantValueByName(n)
    end

    def eachConstantValue(&blk)
      evalEnv.eachConstantValue(&blk)
    end

    ## Set genvar value

    def setGenvarValue(n,e)
      evalEnv.setGenvarValue(n,e)
    end

    def getGenvarValueByName(n)
      evalEnv.getGenvarValueByName(n)
    end

    def removeGenvarValueByName(n)
      evalEnv.removeGenvarValueByName(n)
    end

    def genvarHash
      evalEnv.genvarHash
    end


    def dupEvalEnv
      evalEnv.dup()
    end


    ## Override a parameter value and propagate it (recalculate all parameter/localparam values)

    def setParameterValue(name, value)
      if name.is_a?(Parameter) || name.is_a?(ModuleParameter) || name.is_a?(InstanceParameter) then
        name = name.name
      end

      if name.is_a?(String) then
        @overwriteParameterHash ||= {}
        @overwriteParameterHash[name] = value
        setConstantValue(name, value)
        updateParameterValues
      else
        raise VerilogImplementationError.new("#{self.class.to_s}.setParameterValue(#{name}, #{value}) first argument type must be String, type=#{name.class.to_s}")
      end
    end

    ## Remove an overridden parameter value and propagate the change (recalculate all parameter/localparam values)

    def removeParameterValue(name)
      if name.is_a?(Parameter) || name.is_a?(ModuleParameter) || name.is_a?(InstanceParameter) then
        name = name.name
      end
      if name.is_a?(String) then
        @overwriteParameterHash ||= {}
        @overwriteParameterHash.delete(name)
        removeConstantValueByName(name)
        updateParameterValues
      else
        raise VerilogImplementationError.new("#{self.class.to_s}.removeParameterValue(#{name}) first argument type must be String, type=#{name.class.to_s}")
      end
    end

    ## Recalculate other parameter/localparam values
    ## Do not recalculate parameters that have been explicitly overridden

    def updateParameterValues
      findParameterByName(/.*/).each do |param|
        unless @overwriteParameterHash[param.name] then
          setConstantValue(param.name, param.expression.eval(evalEnv))
        end
      end
    end

  end
end
