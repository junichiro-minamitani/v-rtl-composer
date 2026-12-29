# Copyright (c) 2017-2026 Junichiro Minamitani
# Supported by Verification Technology Inc.

module VRtlComposer
  class InstancePort < VerilogObject

    def addExpression(e)
      @expression = e
      e.setParent(self)
    end

    def addLhsExpression(e)
      @expression = e
      e.setParent(self)
    end

    def addModulePort(e)
      #@modulePortRef = e
      add(e.name)
      @direction = e.direction

      if e.bitRange then
        @bitRange = e.bitRange.duplicate
      end
      @signed = e.signed

      # Do not use @varType when creating or copying from a ModulePort
      #@varType = e.varType
      if e.varType == :integer && @bitRange.nil? then
        @bitRange = BitRangeDefinition.new(NumberConstant.new(31, :integer),:":",NumberConstant.new(0, :integer))
        @signed = :signed
      end

      @vhdlDefinedType = e.vhdlDefinedType
    end

    def addSymbol(e)
      case e
      when :input, :output, :inout
        @direction = e
      when :signed
        @signed = e
      when :wire, :reg, :integer, :logic
        @varType = e
      when :open
        @open = e
      end
    end


    def addBitRangeDefinition(e)
      @bitRange = e
      @bit_range_valid = true
    end

    def setBitRange(bit_range, valid)
      @bitRange = bit_range
      @bit_range_valid = valid
    end

    def direction
      @direction
    end

    def varType
      @varType
    end

    def signed
      @signed
    end

    def bitRange
      @bitRange || @vhdlDefinedType && @vhdlDefinedType.bitRange
    end

    def setLeaveOpen
      @leaveOpen = true
    end

    def leaveOpen?
      @leaveOpen || @open
    end

    def to_s
      ".#{@name}(#{@expression})"
    end

    def to_vhdl
      "%-32s => %s" % ["#{@name}#{@bit_range_valid && vhdl(@bitRange)}",(leaveOpen? ? "open" : vhdl(@expression))]
    end

    def leftBig?(env=nil)
      env ||= parent.evalEnv
      if @bitRange then
        return @bitRange.leftBig?(env)
      else
        return true
      end
    end

    def lsb(env=nil)
      env ||= parent.evalEnv
      if @bitRange then
        return @bitRange.lsb(env) 
      elsif @vhdlDefinedType then
        return @vhdlDefinedType.lsb(env)
      else
        return 0
      end
    end

    def msb(env=nil)
      env ||= parent.evalEnv
      if @bitRange then
        return @bitRange.msb(env) 
      elsif @vhdlDefinedType then
        return @vhdlDefinedType.msb(env)
      else
        return 0
      end
    end

    def bitWidth(env=nil)
      env ||= parent.evalEnv
      if @bitRange then
        return @bitRange.bitWidth(env) 
      elsif @vhdlDefinedType then
        return @vhdlDefinedType.bitWidth(env)
      else
        return 1
      end
    end

    def expression
      @expression
    end

    def addVhdlSubTypeSpecifier(e)
      @vhdlDefinedType = e
    end

    def dup
      newobj = InstancePort.new(@name, @bitRange, @varType, @signed, @direction, @expression, @vhdlDefinedType, @open)
      # Written so that modulePort is not copied
      newobj
    end

    def link(env)
      if !@modulePortRef && parent && parent.moduleRef then
        modPort = parent.moduleRef.findPortByName(@name)
        add(modPort)
      end
      if @direction == :output && @expression && @expression.is_a?(Expression) then
        begin
          @expression = LhsExpression.convert(@expression)
        rescue VerilogImplementationError
          raise VerilogImplementationError.new("illegal connection of output port, expression=#{@expression}")
        end
      end
      @bitRange.toConstant(env) if @bitRange
    end

    def changeDirection
      case @direction
      when :input
        @direction = :output

      when :output
        @direction = :input
        # Fix conflicting attributes during automatic generation
        if @varType == :reg then
          @varType = nil
        elsif @varType == :integer then
          @varType = nil
          @bitRange = BitRangeDefinition.new(NumberConstant.new(31, :integer), :":", NumberConstant.new(0, :integer))
          @signed = :signed
        end
      end
    end

    def expand(env)
      newobj = InstancePort.new(@name)
      newobj.add(@expression.expand(env)) if @expression
      newobj.add(@modulePortRef) if @modulePortRef
      # Call addBitRangeDefinition() directly because the argument bitRange may not have the expected class
      #newobj.addBitRangeDefinition(@bitRange.expand(env)) if @bitRange
      newobj.setBitRange(@bitRange.expand(env), @bit_range_valid) if @bitRange
      newobj.add(@varType) if @varType
      newobj.add(@signed) if @signed
      newobj.add(@direction) if @direction
      newobj.add(@vhdlDefinedType) if @vhdlDefinedType
      newobj.add(@open) if @open

      newobj.setSourceFileName(sourceFileName)
      newobj.setSourceLineNumber(sourceLineNumber)

      return newobj
    end

    def duplicate
      newobj = InstancePort.new(@name.dup)
      newobj.add(@expression.duplicate) if @expression
      #newobj.add(@modulePortRef) if @modulePortRef
      # Call addBitRangeDefinition() directly because the argument bitRange may not have the expected class
      #newobj.addBitRangeDefinition(@bitRange.duplicate) if @bitRange
      newobj.setBitRange(@bitRange.duplicate, @bit_range_valid) if @bitRange
      newobj.add(@varType) if @varType
      newobj.add(@signed) if @signed
      newobj.add(@direction) if @direction
      newobj.add(@vhdlDefinedType) if @vhdlDefinedType # Do not copy
      newobj.add(@open) if @open

      return newobj
    end

    def makeConnection(topmodule)
      if @expression.is_a?(LhsExpression) then
        @expression.setInstanceOutputPort
      end
      if @expression then
        @expression.makeConnection(topmodule) 
      end
    end

    def propergateGroup(group)
      @expression.propergateGroup(group) if @expression
    end

    def connect(net)
      if @direction == :output then
        vref = LhsVariable.new(net.name)
      else
        vref = VariableReference.new(net.name)
      end
      vref.connect(net)
      add(vref)
    end

    def disconnect
      if @expression then
        @expression.disconnect if @expression.is_a?(Connectable)
        @expression = nil
      end
    end

    def addConnection(net)
      add(net.declaration)
    end

    def connectedNet
      if @expression then
        connectList = @expression.connectedNet
        if connectList.is_a?(Array) then
          return connectList
        elsif connectList
          return [connectList]
        end
      end
      return nil
    end

  end
end
