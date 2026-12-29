# Copyright (c) 2017-2026 Junichiro Minamitani
# Supported by Verification Technology Inc.

module VRtlComposer
  class VerilogModuleInterface < VerilogObject
    include VhdlTypeExtensionModule

    def addSymbol(e)
      case e
      when :input, :output, :inout
        @direction = e
      when :signed 
        @signed = e
      when :reg, :wire, :logic, :integer , :real
        @varType = e
      end
    end

    def addBitRangeDefinition(e)
      @bitRange = e
      e.setParent(self)
    end

    def addVhdlRangeDefinition(e)
      add(BitRangeDefinition.new(e))
    end

    def direction
      @direction
    end

    def signed
      @signed
    end

    def varType
      @varType
    end

    def bitRange
      @bitRange || super
    end

    def leftBig?(env=nil)
      (br = bitRange) && (br.leftSide.eval(env) >= br.rightSide.eval(env)) || true
    end


    def lsb(env=nil)
      @bitRange && @bitRange.lsb(env || parent.evalEnv) || super(env || parent.evalEnv) || 0
    end

    def msb(env=nil)
      @bitRange && @bitRange.msb(env || parent.evalEnv) || super(env || parent.evalEnv) || 0
    end

    def bitWidth(env=nil)
      @bitRange && @bitRange.bitWidth(env || parent.evalEnv) || super(env || parent.evalEnv) || 1
    end

    def bitPattern(env=nil)
      @bitRange && @bitRange.bitPattern(env || parent.evalEnv) || super(env || parent.evalEnv) || 1
    end

    def validBitMask(env=nil)
      @bitRange && @bitRange.validBitMask(env || parent.evalEnv) || super(env || parent.evalEnv) || 1
    end

    def arrayDimension
      return 0
    end

    def duplicate
      newobj = self.class.new(@name.dup)
      newobj.add(@direction) if @direction
      newobj.add(@signed) if @signed
      newobj.add(@varType) if @varType
      newobj.add(@bitRange.duplicate) if @bitRange
      newobj.add(@array.duplicate) if @array
      newobj.add(@expression.duplicate) if @expression
      newobj.add(vhdlDefinedType.duplicate) if vhdlDefinedType
      return newobj
    end

  end


  class ModuleParameter < VerilogModuleInterface
    def addExpression(e)
      @expression = e
    end

    def expression
      @expression
    end

    def bitWidth(env=nil)
      env ||= parent.evalEnv
      if br = bitRange then
        return br.bitWidth(env)
      elsif @varType == :real then
        return 64
      elsif @varType == :integer then
        return 32
      elsif @expression
        return @expression.bitWidth(env)
      else
        return 1
      end
    end

    def bitPattern(env=nil)
      env ||= parent.evalEnv
      if br = bitRange then
        return br.bitPattern(env)
      elsif @varType == :real then
        return 0xffffffffffffffff
      elsif @varType == :integer then
        return 0xffffffff
      elsif @expression
        return @expression.bitPattern(env)
      else
        return 1
      end
    end

    def validBitMask(env)
      if br = bitRange then
        return br.validBitMask(env)
      elsif @varType == :real then
        return 0xffffffffffffffff
      elsif @varType == :integer then
        return 0xffffffff
      elsif @expression
        return @expression.validBitMask(env)
      else
        return 1
      end
    end

    def to_s
      tab("parameter\t#{@signed}\t#{@varType}#{@bitRange}\t#{@name} = #{@expression}")
    end

    def vhdl_direction
      case @direction
      when :input
        :in
      when :output
        :out
      when :inout
        :inout
      else
        ""
      end
    end

    def vhdl_expression_string
      if @expression then
        ":=\t%s" % vhdl(@expression)
      else
        ""
      end
    end

    def to_vhdl
      tab("%-32s: %s\t%s\t%s" % [@name, vhdl_direction, vhdlTypeString("integer"), vhdl_expression_string])
    end

    def duplicate
      newobj = super
      newobj.add(@expression.duplicate) if @expression
      return newobj
    end

  end


  class PortDeclaration < VerilogModuleInterface
    include Connectable

    def addExpressionInDeclaration(e)
      @expression = e
      e.setParent(self)
      e.setSourceFileName(sourceFileName)
      e.setSourceLineNumber(sourceLineNumber)
    end

    def expression
      @expression
    end

    def addAttribute(e)
      @attribute_list ||= []
      @attribute_list.push(e)
    end

    def attribute_list
      @attribute_list
    end

    def addPortDeclaration(e)
      add(e.name)
      @direction = e.direction
      @varType = e.varType
      @signed = e.signed
      @bitRange = e.bitRange
      @expression = e.expression
      @attribute_list = e.attribute_list
      setSourceFileName(e.sourceFileName)
      setSourceLineNumber(e.sourceLineNumber)
    end

    # Originally this called addPortDeclaration(), but the InstancePort's
    # connected net (expression) was being assigned to the ModulePort's
    # initial value expression, so it was changed to copy fields directly.

    def addInstancePort(e)
      add(e.name)
      @direction = e.direction
      @varType = e.varType
      @signed = e.signed
      @bitRange = e.bitRange
      setSourceFileName(e.sourceFileName)
      setSourceLineNumber(e.sourceLineNumber)
    end

    def dup
      newObj = self.class.new(@name,@varType,@direction,@signed,@bitRange, @expression, @attribute_list)
      newObj.copyVhdlAttribute(self)
      newObj
    end

    def initial_value_expression
      if @expression.is_a?(ExpressionInDeclaration) then
        @expression.to_s
      else
        ""
      end
    end

    def to_s
      text = tab("")
      ts = "\t"
      if @attribute_list then
        text += "#{@attribute_list.map{|a| a.to_s}.join} "
      end
      text += "#{@direction}\t#{@varType}\t#{@signed}\t#{@bitRange}\t#{@name}#{initial_value_expression}"
      text
    end

    def drive?
      return @direction == :input || @direction == :inout
    end

    def setLeaveOpen
      @leaveOpen = true
    end

    def leaveOpen?
      @leaveOpen
    end


    def setAssignmentMode
      if @expression then
        if @varType == :reg || @varType == :logic  then
          @expression.setProceduralAssignment
        else
          @expression.setContinuousAssignment
        end
      end
    end

    def makeConnection(topmodule)
      super
      if @bitRange then
        @bitRange.leftSide.makeConnection(topmodule) if @bitRange.leftSide
        @bitRange.rightSide.makeConnection(topmodule) if @bitRange.rightSide
      end
      if @expression.is_a?(ExpressionInDeclaration) then
        if net = topmodule.findConnectionByName(@name) then
            net.connect(@expression)
            setAssignmentMode
            @expression.makeConnection(topmodule) 
        else
          raise VerilogImplementationError.new("Connection '#{@name}' is not found")
        end
      end
    end

    def check
      unless @direction == :input || @direction == :output || @direction == :inout then
        printWarning "ModulePort '#{@name}' does not have direction"
      end
      unless connectedNet then
        printWarning "ModulePort '#{@name}' does not any connection"
      end
    end

    def changeDirection
      case @direction
      when :input
        @direction = :output

      when :output
        @direction = :input
        # Fix conflicting attributes
        if @varType == :reg then
          @varType = nil
        elsif @varType == :integer then
          @varType = nil
          @bitRange = BitRangeDefinition.new(NumberConstant.new(31, :integer), :":", NumberConstant.new(0, :integer))
          @signed = :signed
        end
      end
    end

    def addReg(net)
      if @name != net.name then
        raise VerilogImplementationError.new("Reg '#{net.name}' can not connect with ModulePort '#{@name}', different name")
      elsif @direction != :output then
        raise VerilogImplementationError.new("Reg '#{net.name}' can not connect with ModulePort '#{@name}', direction=#{@direction}")
      end
    end

    def addWire(net)
      if @name != net.name then
        raise VerilogImplementationError.new("Wire '#{net.name}' can not connect with ModulePort '#{@name}', different name")
      end
    end

    def addLogic(net)
      if @name != net.name then
        raise VerilogImplementationError.new("Logic '#{net.name}' can not connect with ModulePort '#{@name}', different name")
      end
    end

    def group
      return nil
    end

    def verilogDirection(d)
      case d
      when :in
        :input
      when :out
        :output
      else
        d
      end
    end

    def vhdlDirection(d)
      case d
      when :input
        :in
      when :output
        :out
      else
        d
      end
    end

    def to_vhdl
      tab("%-32s: %s\t%s%s" % [@name,vhdlDirection(@direction), vhdlTypeString, vhdl(@expression)])
    end

    def duplicate
      newobj = super
      newobj.add(@expression.duplicate) if @expression
      @attribute_list.each{|atr| newobj.add(atr.duplicate)} if @attribute_list
      newobj.setLeaveOpen if @leaveOpen
      return newobj
    end

  end

  class ModulePort < PortDeclaration
  end

  class FunctionPort < PortDeclaration
    def addClass(e)
      if e == VhdlSignal then
        @vhdl_port_decl = "signal "
      elsif e == VhdlVariable then
        @vhdl_port_decl = "variable "
      elsif e == VhdlConstant then
        @vhdl_port_decl = "constant "
      else
        raise VerilogImplementationError.new("Error add class '#e{e}' for class 'TaskPort'")
      end
    end

    def to_vhdl
      tab("%s%s: %s %s%s" % [@vhdl_port_decl, @name, vhdlDirection(@direction), vhdlTypeString, vhdl(@expression)])
    end

    def duplicate
      newobj = super
      newobj.addClass(VhdlSignal) if @vhdl_port_decl =~ /signal/i
      newobj.addClass(VhdlVariable) if @vhdl_port_decl =~ /variable/i
      newobj.addClass(VhdlConstant) if @vhdl_port_decl =~ /constant/i
      return newobj
    end
  end

  class TaskPort < FunctionPort
  end

  class FunctionReturnType < VerilogModuleInterface
    def to_s
      "#{@signed} #{@bitRange} #{@name}"
    end

    def to_vhdl
      vhdlTypeString
    end
  end
end
