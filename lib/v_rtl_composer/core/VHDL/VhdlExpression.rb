# Copyright (c) 2017-2026 Junichiro Minamitani
# Supported by Verification Technology Inc.

module VRtlComposer
  class VhdlBitUnionElement < VerilogObject
    def addSymbol(s)
      if s == :others then
        @bitRange = :others
        @value = true
      elsif s == :"=>" then
        @value = true
      end
    end

    def addBitSelector(e)
      @bitRange = e
    end

    def addExpression(e)
      if @value then
        @expression = e
      else
        @bitRange = e 
      end
    end

    def bitRange
      @bitRange
    end

    def expression
      @expression
    end

    def others
      return (@bitRange == :others)
    end

    def bitWidth(env)
      if @bitRange.is_a?(BitSelector) then
        return @bitRange.bitWidth(env)
      else
        return nil
      end
    end

    def validBitMask(env)
      if @bitRange.is_a?(BitSelector) then
        return @bitRange.validBitMask(env)
      else
        return nil
      end
    end


    def eval(env)
      if @bitRange.is_a?(BitSelector) then
        (@expression.eval(env) & @bitRange.bitPattern.lsb(env)) << @bitRange.lsb(env)
      elsif @bitRange == :others then
        val = @expression.eval(env)
        if val == 0 then
          return 0
        else
          return -1
        end
      else
        @expression.eval(env)
      end
    end

    def expand(env)
      newobj = VhdlBitUnionElement.new
      if @bitRange == :others then
        newobj.add(:others)
      elsif @bitRange then
        newobj.add(@bitRange.expand(env))
      end
      if @value then
        newobj.add(:"=>")
        newobj.add(@expression)
      end
      return newobj
    end

    def duplicate
      newobj = VhdlBitUnionElement.new
      if @bitRange == :others then
        newobj.add(:others)
      elsif @bitRange then
        newobj.add(@bitRange.duplicate)
      end
      if @value then
        newobj.add(:"=>")
        newobj.add(@expression.duplicate)
      end
      return newobj
    end


    def makeConnection(topmodule)
      @bitRange.leftSide.makeConnection(topmodule) if @bitRange.is_a?(BitSelector) && bitRange.leftSide
      @bitRange.rightSide.makeConnection(topmodule) if @bitRange.is_a?(BitSelector) && bitRange.rightSide
      @expression.makeConnection(topmodule) if @expression
    end

    # Fixed because @bitRange must not be enclosed in parentheses: vhdl(@bitRange) => @bitRange.vhdl_notation
    # TODO: It may be better to use VhdlValueRange instead of BitSelector (VhdlValueRange does not add parentheses in to_vhdl),
    # but BitSelector is used in multiple places so this needs verification.

    def bit_range_string
      if @bitRange == :others then
        @bitRange
      elsif @bitRange then
        @bitRange.vhdl_notation
      end
    end

    def to_vhdl
      "#{bit_range_string} => #{vhdl(@expression)}"
    end
  end

  class VhdlMultipleValues < Expression
    def addExpression(e)
      @expressionList ||= []
      @expressionList.push(e)
    end

    def addVhdlBitUnionElement(e)
      @expressionList ||= []
      @expressionList.push(e)
    end

    def expressionList
      @expressionList ||= []
      @expressionList
    end

    def length
      @expressionList.length
    end

    def getExpression(i)
      @expressionList[i]
    end

    def to_vhdl
      "("+@expressionList.dup.map!{|e| vhdl(e)}.join(",")+")"
    end


    def generateObject
      if @expressionList && (@expressionList.length == 1) && !@expressionList.index{|e| e.is_a?(VhdlBitUnionElement) || e.is_a?(VhdlMultipleValues)} then
        return Parenthesis.new(@expressionList[0])
      else
        return self
      end
    end

    def generateBitUnion
      if @expressionList && (@expressionList.length > 0) && !@expressionList.index{|e| e.is_a?(VhdlMultipleValues)} then
        obj = VhdlBitUnion.new
        @expressionList.each{|e| obj.add(e)}
        return obj
      else
        return self
      end
    end

    def generateArray(size, env=nil)
      if @expressionList then
        if i = @expressionList.index{|e| e.is_a?(VhdlBitUnionElement) && e.others} then
          result = Array.new(size, @expressionList[i].expression)
        elsif size.is_a?(Integer)
          result = Array.new(size)
        else
          result = Array.new
        end
        @expressionList.each_with_index do |element, index|
          if element.is_a?(VhdlBitUnionElement) then
            if !element.others && element_index = element.bitRange then
              if element_index.is_a?(BitSelector) then
                element_index.range(env).each {|i| result[i] = element.expression}
              elsif element_index.is_a?(Expression) then
                result[element_index.eval(env)] = element.expression
              else
                raise VerilogImplementationError.new("Not supported format: MultipleValues.generateArray() '#{vhdl(element)}' in '#{to_vhdl}'")
              end
            end
          elsif element.is_a?(VhdlMultipleValues) then
            result[index] = element.generateArray(nil, env)
          elsif element.is_a?(Expression) then
            result[index] = element
          else
            raise VerilogImplementationError.new("Not supported format: MultipleValues.generateArray() '#{vhdl(element)}' in '#{to_vhdl}'")
          end
        end
        return result
      else
        return []
      end
    end

    def expand(env)
      newobj = VhdlMultipleValues.new
      if @expressionList then
        @expressionList.each {|expr| newobj.add(expr.expand(env))}
      end
      return newobj
    end

    def duplicate
      newobj = VhdlMultipleValues.new
      if @expressionList then
        @expressionList.each {|expr| newobj.add(expr.duplicate)}
      end
      return newobj
    end

    def makeConnection(topmodule)
      if @expressionList then
        @expressionList.each {|expr| expr.makeConnection(topmodule)}
      end
    end
  end


  class VhdlBitUnion < Expression
    def addVhdlBitUnionElement(e)
      @elementList ||= []
      @elementList.push(e)
    end

    def to_vhdl
      "(#{@elementList.dup.map!{|e| vhdl(e)}.join(',')})"
    end


  # def bitWidth(env)
  #   totalWidth = 0
  #   @expressionList && @expressionList.each {|e| totalWidth += e.bitWidth(env)}
  #   return totalWidth
  # end

    def eval(env)
      value = 0
  		others = 0
  		bitmask = 0
      if @elementList then
        @elementList.each do |e| 
          if e.others then
            others = e.eval(env)
          elsif e.bitRange then
            bitmask |= e.validBitMask(env)
            value |= e.eval(env)
          end
        end
      end
      return others & ~bitmask | value & bitmask
    end


    def expand(env)
      newobj = VhdlBitUnion.new
      if @elementList then
        @elementList.each do |e| 
          newobj.add(e.expand(env))
        end
      end
      return newobj
    end

    def duplicate
      newobj = VhdlBitUnion.new
      if @elementList then
        @elementList.each do |e| 
          newobj.add(e.duplicate)
        end
      end
      return newobj
    end

    def makeConnection(topmodule)
      if @elementList then
        @elementList.each do |e| 
          e.makeConnection(topmodule) if e
        end
      end
    end

  # def connectedNet
  #   connectList = []
  #   if @expressionList then
  #     @expressionList.each do |expr| 
  #       if expr then
  #         net = expr.connectedNet 
  #         if net.is_a?(Array) then
  #           connectList += net
  #         elsif net then
  #           connectList.push(net)
  #         end
  #       end
  #     end
  #   end
  #   return connectList
  # end


  # def propergateGroup(group)
  #   if @expressionList then
  #     @expressionList.each do |e| 
  #       e.propergateGroup(group) if e
  #     end
  #   end
  # end

  # def addWireArray(wireArray)
  #   wireArray.each do |e| 
  #     add(VariableReference.new(e.name))
  #   end
  # end

  # def addRegArray(regArray)
  #   regArray.each do |e| 
  #     add(VariableReference.new(e.name))
  #   end
  # end

  # def addModulePortArray(modPortArray)
  #   modPortArray.each do |e| 
  #     add(VariableReference.new(e.name))
  #   end
  # end

  end


  class VhdlMember < Expression

    def addString(e)
      @name = e
    end

    def addIdentifier(e)
      @name = e.value
      setSourceFileName(e.fileName)
      setSourceLineNumber(e.lineNumber)
    end

    def to_vhdl
      @name
    end

    def to_s
      to_vhdl
    end

    def expand(env)
      return VhdlMember.new(@name)
    end

    def duplicate
      return VhdlMember.new(@name.dup)
    end

    def makeConnection(env)
    end
  end

  class VhdlAttributeArgument < VerilogObject
    def addExpression(e)
      @expression = e
    end

    def expression
      @expression
    end

    def expand(env)
      newobj = VhdlAttributeArgument.new
      newobj.add(@expression.expand(env)) if @expression
      return newobj
    end

    def duplicate
      newobj = VhdlAttributeArgument.new
      newobj.add(@expression.duplicate) if @expression
      return newobj
    end

    def to_s
      to_vhdl
    end

    def to_vhdl
      "(#{vhdl(@expression)})"
    end
  end

  class VhdlAttribute < Expression
    include VariableAccess

    def addVhdlToken(e)
      addString(e.value.to_s.downcase)
      setSourceFileName(e.fileName)
      setSourceLineNumber(e.lineNumber)
    end

    def addIdentifier(e)
      addString(e.value.to_s.downcase)
      setSourceFileName(e.fileName)
      setSourceLineNumber(e.lineNumber)
    end

    def addString(e)
      @name = e
    end

    def name
      @name
    end

    def addExpression(e)
      @expression = e
    end

    def addVhdlAttributeArgument(e)
      @argument = e
    end

    def expression
      @expression
    end

    def to_s
      to_vhdl
    end

    def to_vhdl
      "#{vhdl(@expression)}'#{@name}#{vhdl(@argument)}"
    end


    def bitWidth(env)
      case @name
      when "event"
        1
      when "range", "reverse_range"
        32
      when "high"
        32
      when "low"
        32
      when "left"
        32
      when "right"
        32
      when "length"
        32
      when nil
        if @argument then
          @argument.expression.bitWidth(env)
        else
          1
        end
      else
        raise VerilogImplementationError.new("Not supported attribute: '#{to_s}' at line #{sourceLineNumber} in file '#{sourceFileName}")
      end
    end

    def typeBitWidth(env)
      case @name
      when "event"
        1
      when "range", "reverse_range"
        :integer
      when "high"
        :integer
      when "low"
        :integer
      when "left"
        :integer
      when "right"
        :integer
      when "length"
        :integer
      when nil
        :integer
      else
        raise VerilogImplementationError.new("Not supported attribute: '#{to_s}' at line #{sourceLineNumber} in file '#{sourceFileName}")
      end
    end

    def validBitMask(env)
      case @name
      when "event"
        1
      when "range", "reverse_range"
        0xffffffff
      when "high"
        0xffffffff
      when "low"
        0xffffffff
      when "left"
        0xffffffff
      when "right"
        0xffffffff
      when "length"
        0xffffffff
      when nil
        if @argument then
          @argument.expression.validBitMask(env)
        else
          1
        end
      else
        raise VerilogImplementationError.new("Not supported attribute: '#{to_s}' at line #{sourceLineNumber} in file '#{sourceFileName}")
      end
    end


    def eval(env)
      if @expression.is_a?(VariableReference) then
        (env, vdecl) = getVariableDeclaration(env, @expression.name, true)
        bit_range = (vdecl && vdecl.bitRange || vdecl && (vdef = vdecl.vhdlDefinedType) && vdef.bitRange)

        if vdecl.is_a?(ModulePort) then
          bit_range = vdecl.vhdlDefinedType.bitRange.first
        end

        if bit_range.is_a?(BitRangeDefinition) then
          case @name
          when "event"
            return nil
          when "range"
            return bit_range
          when "reverse_range"
            return VhdlRangeDefinition.new(bit_range.rightSide(env), bit_renge.leftSide(env))
          when "high"
            return bit_range.msb(env)
          when "low"
            return bit_range.lsb(env)
          when "left"
            return bit_range.left(env)
          when "right"
            return bit_range.right(env)
          when "length"
            return bit_range.bitWidth(env)
          when nil
            return @argument && @argument.expression.eval(env)   # string'(".....")
          end
        end
      else
        case @name
        when "high"
          return @expression.msb(env)
        when "low"
          return @expression.lsb(env)
        when "left"
          return @expression.left(env)
        when "right"
          return @expression.right(env)
        when "length"
          return @expression.bitWidth(env)
        end
      end
      printError("unsupported attribute: '#{to_s}' at line #{sourceLineNumber} in file '#{sourceFileName}") # TODO: Should we abort on error?
      nil
    end

    def expand(env)
      new_obj = VhdlAttribute.new(@name)
      new_obj.add(@expression) if @expression
      new_obj.add(@argument) if @argument
      return new_obj
    end

    def duplicate
      new_obj = VhdlAttribute.new(@name.dup)
      new_obj.add(@expression.duplicate) if @expression
      new_obj.add(@argument.duplicate) if @argument
      return new_obj
    end


    def makeConnection(topmodule)
      @expression.makeConnection(topmodule) if @expression
      #@argument.makeConnection(topmodule) if @argument
    end

    def connectedNet
      if @expression then
        net = @expression.connectedNet 
        if net.is_a?(Array) then
          return net
        elsif net then
          return [net]
        end
      end
      return []
    end


    def propergateGroup(group)
      @expression.propergateGroup(group) if @expression
      #@argument.propergateGroup(group) if @argument
    end

    def clock_event_exist
      @name.casecmp?("event")
    end
  end

  class VhdlAssignmentDelay < VerilogObject
    def addExpression(e)
      @delay = e
    end

    def to_vhdl
      " after #{vhdl(@delay)}"
    end

    def expand(env)
      return VhdlAssignmentDelay.new(@delay.expand(env))
    end

    def duplicate
      return VhdlAssignmentDelay.new(@delay.duplicate)
    end
  end

  class VhdlTime < NumberConstant
    def addExpression(e)
      @expression = e
    end

    def addSymbol(e)
      @timeUnit = e
    end

    def to_vhdl
      "#{vhdl(@expression)} #{@timeUnit}"
    end

    def expand(env)
      return VhdlTime.new(@expression.expand(env), @timeUnit)
    end

    def duplicate
      return VhdlTime.new(@expression.duplicate, @timeUnit)
    end
  end

  class VhdlArgumentMap < VerilogObject

    def addExpression(e)
      @expression = e
    end

    def to_s
      to_vhdl
    end

    def to_vhdl
      "#{@name} => #{vhdl(@expression)}"
    end

    def bitWidth(env)
      @expression.bitWidth(env) if @expression
    end

    def validBitMask(env)
      @expression.validBitMask(env) if @expression
    end

    def eval(env)
      @expression.eval(env) if @expression
    end

    def expand(env)
      newObj = VhdlArgumentMap.new(@name)
      newObj.add(@expression.expand(env)) if @expression
      return newObj
    end

    def duplicate
      newObj = VhdlArgumentMap.new(@name.dup)
      newObj.add(@expression.duplicate) if @expression
      return newObj
    end

    def makeConnection(topmodule)
      @expression.makeConnection(topmodule) if @expression
    end


    def connectedNet
      @expression.connectedNet if @expression
    end


    def propergateGroup(group)
      @expression.propergateGroup(group) if @expression
    end

  end
end
