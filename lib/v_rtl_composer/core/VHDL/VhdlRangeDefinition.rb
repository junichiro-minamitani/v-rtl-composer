# Copyright (c) 2017-2026 Junichiro Minamitani
# Supported by Verification Technology Inc.


module VRtlComposer
  class VhdlRangeDefinition < BitRangeDefinition
    include Allow1bitRange

    def leftSide(env=nil)
      unless @rightSide then
        range_value = @leftSide.eval(env)
        if range_value.is_a?(BitRangeDefinition) then
          range_value.leftSide(env)
        else
          raise VerilogImplementationError.new("Format error: #{to_vhdl}")
        end
      else
        @leftSide
      end
    end

    def rightSide(env=nil)
      unless @rightSide then
        range_value = @leftSide.eval(env)
        if range_value.is_a?(BitRangeDefinition) then
          range_value.rightSide(env)
        else
          raise VerilogImplementationError.new("Format error: #{to_vhdl}")
        end
      else
        @rightSide
      end
    end

    def left(env)
      leftSide(env).eval(env)
    end

    def right(env)
      rightSide(env).eval(env)
    end

    def lsb(env)
      [left(env), right(env)].min
    end

    def msb(env)
      [left(env), right(env)].max
    end

    def bitWidth(env)
      unless @rightSide then
        @leftSide.eval(env).bitWidth(env)
      else
        (left(env) - right(env)).abs + 1
      end
    end

    def bitPattern(env)
      2 ** bitWidth(env) - 1
    end

    def validBitMask(env)
      bitPattern(env) << lsb(env)
    end


    def eval(env)
      unless @rightSide then
        @leftSide.eval(env)
      else
        self
      end
    end

    def range(env)
      left = @leftSide.eval(env)

      if left.is_a?(BitRangeBase) then
        return left.range(env)
      end

      right = @rightSide.eval(env)

      if left < right then
        Range.new(left, right)
      else
        Range.new(right,left)
      end
    end

    def to_vhdl
      vhdl_notation
    end

    def makeConnection(topmodule)
      env = topmodule.evalEnv
      leftSide.makeConnection(topmodule) if @expression && leftSide
      rightSide.makeConnection(topmodule) if @expression && rightSide
    end
  end


  class VhdlUnspecifiedRange < BitRangeDefinition
    def addExpression(e)
      @type = e.name
    end

    def to_vhdl
      "#{vhdl(@type)} range <>"
    end

    def duplicate
      newobj = VhdlUnspecifiedRange.new
      newobj.add(@type.dup) if @type
      return newobj
    end
  end

  class VhdlValueRange < VerilogObject
    def addExpression(e)
      @expression ||= []
      @expression.push(e)
      e.setParent(self)
    end

    def leftSide
      @expression[0]
    end

    def separator
      @separator
    end

    def rightSide
      @expression[1]
    end

    def addSymbol(e)
      @direction = e
    end

    def to_vhdl
      "range #{vhdl(@expression[0])} #{@direction} #{vhdl(@expression[1])}"
    end

    def bitWidth(env=nil)
      @expression && @expression.map{|e| e.eval(env).abs.bit_length}.max
    end

    def bitRange
      @expression && self
    end

    def duplicate
      newobj = VhdlValueRange.new
      @expression.each{|e| newobj.add(e.duplicate)} if @expression
      newobj.add(@direction) if @direction
      return newobj
    end
  end
end
