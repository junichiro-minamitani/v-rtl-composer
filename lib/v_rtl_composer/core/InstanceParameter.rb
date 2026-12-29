# Copyright (c) 2017-2026 Junichiro Minamitani
# Supported by Verification Technology Inc.

module VRtlComposer
  class InstanceParameter < VerilogObject

    def addBitRangeDefinition(e)
      @bitRange = e
    end

    def addExpression(e)
      @expression = e
    end

    def addParameter(e)
      @name = e.name()
      @bitRange = e.bitRange()
      @expression = e.expression()
    end

    def addModuleParameter(e)
      @moduleParamRef = e
    end

    def expression
      @expression
    end

    def to_s
      if @name then
        ".#{@name}(#{@expression})"
      else
        @expression.to_s
      end
    end

    def to_vhdl
     "%-32s => %s" % [@name,vhdl(@expression)]
    end

    def expand(env)
      newobj = InstanceParameter.new(@name)
      newobj.add(@bitRange.expand(env)) if @bitRange
      newobj.add(@expression.expand(env)) if @expression
      newobj.add(@moduleParamRef) if @moduleParamRef 
      return newobj
    end

    def makeConnection(topmodule)
      #@bitRange.makeConnection(topmodule) if @bitRange
      @expression.makeConnection(topmodule) if @expression
    end


    def propergateGroup(group)
      #@bitRange.propergateGroup(group) if @bitRange
      @expression.propergateGroup(group) if @expression
    end

    def duplicate
      newobj = InstanceParameter.new(@name.dup)
      newobj.add(@bitRange.duplicate) if @bitRange
      newobj.add(@expression.duplicate) if @expression
      return newobj
    end
  end
end
