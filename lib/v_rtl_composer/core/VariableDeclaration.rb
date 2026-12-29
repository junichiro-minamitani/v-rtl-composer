# Copyright (c) 2017-2026 Junichiro Minamitani
# Supported by Verification Technology Inc.

module VRtlComposer
  class VariableDeclaration < VerilogObject
  end

  class IntegerDeclaration < VariableDeclaration
    include VhdlTypeExtensionModule

    def addAttribute(e)
      @attribute_list ||= []
      @attribute_list.push(e)
    end

    def attribute
      text = ""
      if @attribute_list then
        text += "#{@attribute_list.map{|a| a.to_s}.join} "
      end
      text
    end

    def addArrayDefinition(e)
      @array = e
    end

    def lsb(env=nil)
      return 0
    end

    def msb(env=nil)
      return 31
    end

    def bitWidth(env=nil)
      return 32
    end

    def bitPattern(env=nil)
      return 2**32-1
    end

    def validBitMask(env=nil)
      return bitPattern
    end

    def to_s
      tab("#{attribute}integer\t#{@name}#{@array}")
    end

    def to_vhdl
      tab("variable\t%-32s: %s" % [@name, vhdlTypeString("integer")])
    end

    def makeConnection(topmodule)
    end

    def array
      @array
    end

    def arrayDimension
      @array ? 1 : 0
    end

    def expandNameList(env)
      if vhdlDefinedType then
        member_list = vhdlDefinedType.expandNameList(env)
      else
        member_list = []
      end

      result = []
      if member_list.empty? then
        if @array then
          array.range(env).each {|i| result.push("#{@name}[#{i}]")}
        else
          result.push(@name)
        end
        return result
      else
        member_list.each{|member| result.push("#{@name}#{member}")}
        return result
      end
    end


    def eval(env)
    end

    def expand(env)
      newobj = self.class.new(@name)
      newobj.add(@array.expand(env)) if @array
      @attribute_list.each{|atr| newobj.add(atr)} if @attribute_list
      newobj.add(vhdlDefinedType) if vhdlDefinedType
      newobj.setSourceFileName(sourceFileName)
      newobj.setSourceLineNumber(sourceLineNumber)
      return [newobj]
    end

    def duplicate
      newobj = self.class.new(@name.dup)
      newobj.add(@array.duplicate) if @array
      @attribute_list.each{|atr| newobj.add(atr.duplicate)} if @attribute_list
      newobj.add(vhdlDefinedType.duplicate) if vhdlDefinedType
      newobj.setSourceFileName(sourceFileName)
      newobj.setSourceLineNumber(sourceLineNumber)
      return newobj
    end

    def makeConnection(topmodule)
      if @array then
        @array.leftSide.makeConnection(topmodule) if @array.leftSide
        @array.rightSide.makeConnection(topmodule) if @array.rightSide
      end
    end
  end

  class IntDeclaration < IntegerDeclaration
    def to_s
      tab("#{attribute}int\t#{@name}#{@array}")
    end
  end

  class GenvarDeclaration < IntegerDeclaration
    def to_s
      tab("genvar \t#{@name}#{@array}")
    end

    def expand(env)
      return []
    end
  end

  class Reg < IntegerDeclaration
    def addIdentifier(e)
      @name = e.value
      setSourceFileName(e.fileName)
      setSourceLineNumber(e.lineNumber)
    end

    def addSymbol(e)
      if e == :signed then
        @signed = e
      end
    end

    def signed
      @signed
    end

    def addBitRangeDefinition(e)
      @bitRange = e
      e.setParent(self)
    end

    def bitRange
      @bitRange
    end

    def addExpressionInDeclaration(e)
      @expression = e
      e.setParent(self)
      e.setSourceFileName(sourceFileName)
      e.setSourceLineNumber(sourceLineNumber)
    end

    def expression
      @expression = e
    end

    def dup
      self.class.new(@name,@signed,@bitRange,@array,@expression,@vhdlTypeName,@vhdlValueRange)
    end

    def addInstancePort(port)
      add(port.name)
      @signed = port.signed
      @bitRange = port.bitRange
    end

    def addModulePort(port)
      add(port.name)
      @signed = port.signed
      @bitRange = port.bitRange
    end

    def lsb(env=nil)
      if @bitRange then
        env ||= parent.evalEnv
        return @bitRange.lsb(env)
      else
        return 0
      end
    end

    def msb(env=nil)
      if @bitRange then
        env ||= parent.evalEnv
        return @bitRange.msb(env)
      else
        return 0
      end
    end

    def bitWidth(env=nil)
      if @bitRange then
        env ||= parent.evalEnv
        return @bitRange.bitWidth(env)
      else
        return 1
      end
    end

    def bitPattern(env=nil)
      if @bitRange then
        env ||= parent.evalEnv
        return @bitRange.bitPattern(env)
      else
        return 1
      end
    end

    def validBitMask(env=nil)
      if @bitRange then
        env ||= parent.evalEnv
        return @bitRange.validBitMask(env)
      else
        return 1
      end
    end

    def to_s
      tab("#{attribute}reg \t#{@signed}\t#{@bitRange}\t#{@name}#{@array}#{@expression}")
    end

    def to_vhdl
      tab("signal\t%-32s: %s%s" % [@name, vhdlTypeString, vhdl(@expression)])
    end

    def expand(env)
      newobj = self.class.new(@name)
      newobj.add(@signed) if @signed
      newobj.add(@bitRange.expand(env)) if @bitRange
      newobj.add(@array.expand(env)) if @array
      newobj.add(@expression.expand(env)) if @expression
      @attribute_list.each{|atr| newobj.add(atr)} if @attribute_list
      newobj.add(vhdlDefinedType) if vhdlDefinedType
      newobj.setSourceFileName(sourceFileName)
      newobj.setSourceLineNumber(sourceLineNumber)
      return [newobj]
    end

    def duplicate
      newobj = self.class.new(@name.dup)
      newobj.add(@signed) if @signed
      newobj.add(@bitRange.duplicate) if @bitRange
      newobj.add(@array.duplicate) if @array
      newobj.add(@expression.duplicate) if @expression
      @attribute_list.each{|atr| newobj.add(atr.duplicate)} if @attribute_list
      newobj.add(vhdlDefinedType.duplicate) if vhdlDefinedType
      newobj.setSourceFileName(sourceFileName)
      newobj.setSourceLineNumber(sourceLineNumber)
      return newobj
    end

    def setAssignmentMode
      @expression.setProceduralAssignment
    end

    def makeConnection(topmodule)
      if @bitRange then
        @bitRange.leftSide.makeConnection(topmodule) if @bitRange.leftSide
        @bitRange.rightSide.makeConnection(topmodule) if @bitRange.rightSide
      end
      if @array then
        @array.leftSide.makeConnection(topmodule) if @array.leftSide
        @array.rightSide.makeConnection(topmodule) if @array.rightSide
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
  end

  class Logic < Reg
    def to_s
      tab("#{attribute}logic \t#{@signed}\t#{@bitRange}\t#{@name}#{@array}#{@expression}")
    end
  end

  class Bit < Reg
    def to_s
      tab("#{attribute}bit \t#{@signed}\t#{@bitRange}\t#{@name}#{@array}#{@expression}")
    end
  end

  class Wire < Reg
    def to_s
      if @expression then
        tab("#{attribute}wire\t#{@signed}\t#{@bitRange}\t#{@name}#{@array}#{@expression}")
      else
        tab("#{attribute}wire\t#{@signed}\t#{@bitRange}\t#{@name}#{@array}")
      end
    end

    def to_vhdl
      if @expression then
        tab("signal\t%-32s: %s %s" % [@name, vhdlTypeString, vhdl(@expression)])
      else
        tab("signal\t%-32s: %s" % [@name, vhdlTypeString])
      end
    end

    def setAssignmentMode
      @expression.setContinuousAssignment
    end
  end

  class ExpressionInDeclaration < VerilogObject
    include Connectable
    include Groupable

    def addExpression(e)
      @expression = e
    end

    def expression
      @expression
    end

    def to_s
      " = #{@expression}"
    end

    def to_vhdl
      " := #{vhdl(@expression)}"
    end

    def drive?
      true
    end

    def makeConnection(topmodule)
      @expression.makeConnection(topmodule) if @expression
    end

    def lsb(env)
      parent.lsb(env)
    end

    def msb(env)
      parent.msb(env)
    end

    def bitWidth(env)
      parent.bitWidth(env)
    end

    def bitPattern(env)
      parent.bitPattern(env)
    end

    def validBitMask(env)
      parent.validBitMask(env)
    end

    def expand(env)
      newobj = self.class.new
      newobj.add(@expression.expand(env)) if @expression
      newobj.setSourceFileName(sourceFileName)
      newobj.setSourceLineNumber(sourceLineNumber)
      return [newobj]
    end

    def duplicate
      newobj = self.class.new
      newobj.add(@expression.duplicate) if @expression
      newobj.setSourceFileName(sourceFileName)
      newobj.setSourceLineNumber(sourceLineNumber)
      return newobj
    end

    def eval(env)
      @expression.eval(env) if @expression
    end
  end


  class Parameter < Reg

    def addSymbol(e)
      case e
      when :signed 
        @signed = e
      when :real
        @varType = e
      end
    end

    def addExpression(e)
      @expression = e
    end

    def addExpressionInDeclaration(e)
      raise NoMethodError.new("No method error: #{__method__} for class #{self.class}")
    end

    def addArrayDefinition(e)
      raise NoMethodError.new("No method error: #{__method__} for class #{self.class}")
    end

    def expression
      @expression
    end

    def bitWidth(env=nil)
      if @bitRange then
        env ||= parent.evalEnv
        return @bitRange.bitWidth(env)
      elsif vhdlDefinedType then
        return vhdlDefinedType.bitWidth(env)
      elsif @expression
        return @expression.bitWidth(env)
      else
        return 32
      end
    end

    def bitPattern(env=nil)
      if @bitRange then
        env ||= parent.evalEnv
        return @bitRange.bitPattern(env)
      elsif vhdlDefinedType then
        return vhdlDefinedType.bitPattern(env)
      elsif @expression
        return @expression.bitPattern(env)
      else
        return 2**32-1
      end
    end

    def validBitMask(env=nil)
      if @bitRange then
        env ||= parent.evalEnv
        return @bitRange.validBitMask(env)
      elsif vhdlDefinedType then
        return vhdlDefinedType.validBitMask(env)
      elsif @expression
        return @expression.validBitMask(env)
      else
        return 2**32-1
      end
    end

    def to_s
      tab("#{attribute}parameter #{@signed}\t#{@varType}#{@bitRange}\t#{@name}\t= #{@expression}")
    end

    def to_vhdl
      tab("constant \t%-32s: %s := %s" % [@name, vhdlTypeString("integer"), vhdl(@expression)])
    end

    def expand(env)
      newobj = self.class.new(@name)
      newobj.add(@signed) if @signed
      newobj.add(@bitRange.expand(env)) if @bitRange
      newobj.add(@expression.expand(env)) if @expression
      @attribute_list.each{|atr| newobj.add(atr)} if @attribute_list
      newobj.add(vhdlDefinedType) if vhdlDefinedType
      newobj.setSourceFileName(sourceFileName)
      newobj.setSourceLineNumber(sourceLineNumber)
      return [newobj]
    end

    def duplicate
      newobj = self.class.new(@name.dup)
      newobj.add(@signed) if @signed
      newobj.add(@bitRange.duplicate) if @bitRange
      newobj.add(@expression.duplicate) if @expression
      @attribute_list.each{|atr| newobj.add(atr.duplicate)} if @attribute_list
      newobj.add(vhdlDefinedType.duplicate) if vhdlDefinedType
      newobj.setSourceFileName(sourceFileName)
      newobj.setSourceLineNumber(sourceLineNumber)
      return [newobj]
    end

    def makeConnection(topmodule)
      if @bitRange then
        @bitRange.leftSide.makeConnection(topmodule) if @bitRange.leftSide
        @bitRange.rightSide.makeConnection(topmodule) if @bitRange.leftSide
      end
      @expression.makeConnection(topmodule) if @expression
    end
  end

  class LocalParam < Parameter
    def addArrayDefinition(e)
      raise NoMethodError.new("No method error: #{__method__} for class #{self.class}")
    end

    def to_s
      tab("#{attribute}localparam #{@signed}\t#{@bitRange}\t#{@name}\t= #{@expression}")
    end
  end

  class BitRangeDefinition < VerilogObject
    include BitRangeBase

    def dup
      self.copyTo(BitRangeDefinition.new)
    end
  end

  class ArrayDefinition < VerilogObject
    include BitRangeBase
  end
end
