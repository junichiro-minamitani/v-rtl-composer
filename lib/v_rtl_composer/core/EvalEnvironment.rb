# Copyright (c) 2017-2026 Junichiro Minamitani
# Supported by Verification Technology Inc.

module VRtlComposer
  class EvalEnvironment < VerilogObject

    # Register system functions

    def initialize(*items)
      super
      VerilogSystemFunction.getList.each do |func| 
        addVariable(func)
        func.setParent(self)
      end
    end

    def addVariable(v)
      if v then
        @variableByName ||= {}
        @variableByName[v.name] = v
      end
    end

    def removeVariable(v)
      @variableByName.delete(v.name)
    end

    def findVariableByName(n, getPattern=nil, &getObjName)
      findObjectByPattern("findVariableByName", @variableByName, n, getPattern, &getObjName)
    end

    def addParameterArgument(arg)
      setConstantValue(arg.name, arg.value)
    end

    def removeParameterArgument(arg)
      removeConstantValue(arg.name)
    end

    def setConstantValue(n, e)
      if n then
        n = n.name unless n.is_a?(String)
        @constantExpressionByName ||= {}
        @constantExpressionByName[n] = e
      end
    end


    def getConstantValueByName(n)
      if n then
        n = n.name unless n.is_a?(String)
        return @constantExpressionByName && @constantExpressionByName[n]
      end
    end

    ## eachConstantValue includes all parameters (including localparam)

    def eachConstantValue(&blk)
      if blk.is_a?(Proc) && blk.arity == 2 then
        @constantExpressionByName.each {|name,expr| blk.call(name,expr)} if @constantExpressionByName
      else
        raise VerilogImplementationError.new("EvalEnvironment.eachConstant(&blk) -- argument must by Proc object with 2 arguments")
      end
    end

    def removeConstantValueByName(n)
        @constantExpressionByName && @constantExpressionByName.delete(n)
    end


    # genvar 

    def setGenvarValue(n, e)
      if n then
        n = n.name unless n.is_a?(String)
        @genvarExpressionByName ||= {}
        @genvarExpressionByName[n] = e
      end
    end

    def getGenvarValueByName(n)
      if n then
        n = n.name unless n.is_a?(String)
        return @genvarExpressionByName && @genvarExpressionByName[n]
      end
    end

    ## eachConstantValue includes all parameters (including localparam)

    def genvarHash
      @genvarExpressionByName || {}
    end

    def removeGenvarValueByName(n)
        @genvarExpressionByName && @genvarExpressionByName.delete(n)
    end

    #

    def dup
      newenv = EvalEnvironment.new
      @variableByName && @variableByName.each {|n,v| newenv.addVariable(v)}
      @constantExpressionByName && @constantExpressionByName.each {|n,v| newenv.setConstantValue(n,v)}
      return newenv
    end

    def to_s
      "#<EvalEnvironment: #{@parent && ('parent=%s(%s) '%[@parent.name,@parent.class.to_s])}constantTable=#{@constantExpressionByName}, variableTable=[#{@variableByName && @variableByName.keys.join(', ')}]"
    end
  end
end
