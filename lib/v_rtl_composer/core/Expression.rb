# Copyright (c) 2017-2026 Junichiro Minamitani
# Supported by Verification Technology Inc.

module VRtlComposer
  class Expression < VerilogObject

    def addVerilogToken(e)
      @op = e.value
    end

    def addSymbol(e)
      @op = e
    end

    def addIdentifier(e)
      raise NoMethodError.new("No method error: #{__method__} for class #{self.class} at line #{e.lineNumber} in file '#{e.fileName}'")
    end

    def addString(e)
      raise NoMethodError.new("No method error: #{__method__} for class #{self.class}")
    end

    def setName(e)
      raise NoMethodError.new("No method error: #{__method__} for class #{self.class}")
    end

    def name
      raise NoMethodError.new("No method error: #{__method__} for class #{self.class}")
    end

    def bitPattern(env)
      2**bitWidth(env) - 1 
    end

  end


  class UnaryOp < Expression
    def addExpression(e)
      @expression = e
    end

    def to_s
      "#{@op}#{@expression}"
    end


    def bitWidth(env)
      case @op
      when :"+", :"-", :"~", :not, :abs
        return @expression.bitWidth(env)

      when :"!", :"&", :"|", :"^", :"~&", :"~|", :"~^"
        return 1
      end
    end

    def validBitMask(env)
      case @op
      when :"+", :"-", :"~", :not, :abs
        return @expression.validBitMask(env)

      when :"!", :"&", :"|", :"^", :"~&", :"~|", :"~^"
        return 1
      end
    end

    def eval(env)
      val = @expression.eval(env)
      case @op
      when :"+"
        return val
      when :"-"
        return -val
      when :"~", :not
        return ~val
      when :"!"
        return val ? 1 : 0
      when :abs
        return val.abs

      when :"&"
        bp = @expression.bitPattern(env)
        return (bp == val) ? 1 : 0
      when :"~&"
        bp = @expression.bitPattern(env)
        return (bp == val) ? 0 : 1

      when :"|"
        return (val == 0) ? 0 : 1
      when :"~|"
        return (val == 0) ? 1 : 0

      when :"^", :"~^"
        bw = @expression.bitWidth(env)
        result = 0
        bw.times {|i| result = result ^ (val & (1<<i))}
        if @op == :"~^" then
          result ^= 1
        end
        return result
      else
        raise VerilogImplementationError.new("invalid operator '#{to_s}'")
      end
    end

    def expand(env)
      expr = @expression.expand(env)
      newObj = UnaryOp.new
      newObj.add(@op)
      newObj.add(expr)

      if expr.is_a?(NumberConstant) then
        constObj = NumberConstant.new(newObj.eval(env))
        return constObj
      else
        return newObj
      end
    end


    def makeConnection(topmodule)
      @expression.makeConnection(topmodule) if @expression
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
    end

    def to_vhdl
      "#{@op} #{vhdl(@expression)}"
    end

    def clock_event_exist
      @expression.clock_event_exist if @expression
    end

    def duplicate
      newobj = UnaryOp.new
      newobj.add(@op) if @op
      newobj.add(@expression.duplicate) if @expression
      return newobj
    end
  end

  class BinaryOp < Expression
    def addExpression(e)
      if !@leftExpression then
        addLeftExpression(e)
      else
        addRightExpression(e)
      end
    end

    def addLeftExpression(e)
      @leftExpression = e
    end

    def addRightExpression(e)
      @rightExpression = e
    end

    def to_s
      "#{@leftExpression} #{@op} #{@rightExpression}"
    end

    def bitWidth(env)
      case @op
      when :"<", :"<=", :">", :">=", :"==", :"=", :"!=", :"/=", :"===", :"!==", :"&&", :"||"
        return 1
      else
        lw = @leftExpression.bitWidth(env)
        rw = @rightExpression.bitWidth(env)
        if lw && lw >= rw then
          return lw
        else
          return rw
        end
      end
    end

    def validBitMask(env)
      case @op
      when :"<", :"<=", :">", :">=", :"==", :"=", :"!=", :"/=", :"===", :"!==", :"&&", :"||"
        return 1
      else
        lw = @leftExpression.validBitMask(env)
        rw = @rightExpression.validBitMask(env)
        if lw && lw >= rw then
          return lw
        else
          return rw
        end
      end
    end

    def eval(env)
      e1 = @leftExpression.eval(env)
      e2 = @rightExpression.eval(env)

      case @op
      when :"**"
        return e1 ** e2
      when :"*"
        return e1 * e2
      when :"/"
        return e1 / e2
      when :"%", :mod
        return e1 % e2
      when :rem
        return e1.remainder(e2)
      when :"+"
        return e1 + e2
      when :"-"
        return e1 - e2
      when :"<<", :sla , :sll
        return e1 << e2
      when :">>", :sra
        return e1 >> e2
      when :srl
        return (e1 & validBitMask(env)) >> e2
      when :rol
        mask = validBitMask(env)
        return ((e1 << e2) & mask) | ((mask & e1) >> (bitWidth(env)-e2))
      when :ror
        mask = validBitMask(env)
        return ((e1 & mask) >> e2) | ((e1 << (bitWidth(env)-e2)) & mask)
      when :"<<<"
        return e1 << e2
      when :">>>"
        return e1 >> e2
      when :"&" , :and
        return e1 & e2
      when :"~&"
        return ~(e1 & e2)
      when :"^" , :xor
        return e1 ^ e2
      when :"~^" , :xnor
        return ~(e1 ^ e2)
      when :"|" , :or
        return e1 | e2
      when :"~|"
        return ~(e1 | e2)
      when :"<"
        return (e1 < e2)? 1 : 0
      when :"<="
        return (e1 <= e2)? 1 : 0
      when :">"
        return (e1 > e2)? 1 : 0
      when :">="
        return (e1 >= e2)? 1 : 0
      when :"==", :"="
        return (e1 == e2)? 1 : 0
      when :"!=", :"/="
        return (e1 != e2)? 1 : 0
      when :"==="
        return (e1 == e2)? 1 : 0
      when :"!=="
        return (e1 != e2)? 1 : 0
      when :"&&"
        return ((e1 != 0) ? 1 : 0) & ((e2 != 0) ? 1 : 0)
      when :"||"
        return ((e1 != 0) ? 1 : 0) | ((e2 != 0) ? 1 : 0)
      else
        raise VerilogImplementationError.new("invalid operator '#{to_s}'")
      end
    end

    def expand(env)
      left = @leftExpression.expand(env)
      right = @rightExpression.expand(env)

      newobj = BinaryOp.new
      newobj.add(@op)
      newobj.add(left)
      newobj.add(right)

      if left.is_a?(NumberConstant) && right.is_a?(NumberConstant) then
        constObj = NumberConstant.new(newobj.eval(env))
        return constObj
      elsif @op == :"&&" then
        if left.is_a?(NumberConstant) then
          return (left.eval(env) == 0) ? left : right
        elsif right.is_a?(NumberConstant) then
          return (right.eval(env) == 0) ? right : left
        else
          return newobj
        end
      elsif @op == :"||" then
        if left.is_a?(NumberConstant) then
          return (left.eval(env) == 0) ? right : left
        elsif right.is_a?(NumberConstant) then
          return (right.eval(env) == 0) ? left : right
        else
          return newobj
        end
      elsif @op == :"&" then
        if left.is_a?(NumberConstant) then
          return (left.eval(env) == 0) ? left : newobj
        elsif right.is_a?(NumberConstant) then
          return (right.eval(env) == 0) ? right : newobj
        else
          return newobj
        end
      elsif @op == :"|" then
        if left.is_a?(NumberConstant) then
          return (left.eval(env) == 0) ? right : newobj
        elsif right.is_a?(NumberConstant) then
          return (right.eval(env) == 0) ? left : newobj
        else
          return newobj
        end
      else
        return newobj
      end
    end

    def makeConnection(topmodule)
      @leftExpression.makeConnection(topmodule) if @leftExpression
      @rightExpression.makeConnection(topmodule) if @rightExpression
    end

    def connectedNet
      connectList = []
      for expr in [@leftExpression, @rightExpression] do
        if expr then
          net = expr.connectedNet 
          if net.is_a?(Array) then
            connectList += net
          elsif net then
            connectList.push(net)
          end
        end
      end
      return connectList
    end

    def propergateGroup(group)
      @leftExpression.propergateGroup(group) if @leftExpression
      @rightExpression.propergateGroup(group) if @rightExpression
    end

    def to_vhdl
      "#{vhdl(@leftExpression)} #{@op} #{vhdl(@rightExpression)}"
    end

    def rightExpression
      @rightExpression
    end

    def clock_event_exist
      @leftExpression && @leftExpression.clock_event_exist || @rightExpression && @rightExpression.clock_event_exist
    end

    def duplicate
      newobj = BinaryOp.new
      newobj.add(@op) if @op
      newobj.add(@leftExpression.duplicate) if @leftExpression
      newobj.add(@rightExpression.duplicate) if @rightExpression
      return newobj
    end
  end

  class ConditionalOp < Expression
    def addExpression(e)
      if !@condExpression then
        addCondExpression(e)
      elsif !@thenExpression then
        addThenExpression(e)
      else
        addElseExpression(e)
      end
    end

    def addCondExpression(e)
      @condExpression = e
    end

    def addThenExpression(e)
      @thenExpression = e
    end

    def addElseExpression(e)
      @elseExpression = e
    end

    def to_s
      "#{@condExpression} ? #{@thenExpression} : #{@elseExpression}"
    end

    def bitWidth(env)
      tw = @thenExpression.bitWidth(env)
      ew = @elseExpression.bitWidth(env)
      if tw >= ew then
        return tw
      else
        return ew
      end
    end

    def validBitMask(env)
      tw = @thenExpression.validBitMask(env)
      ew = @elseExpression.validBitMask(env)
      if tw >= ew then
        return tw
      else
        return ew
      end
    end

    def eval(env)
      (@condExpression.eval(env) != 0) ? @thenExpression.eval(env) : @elseExpression.eval(env)
    end

    def expand(env)
      condExpr = @condExpression.expand(env)
      thenExpr = @thenExpression.expand(env)
      elseExpr = @elseExpression.expand(env)

      if condExpr.is_a?(NumberConstant) then
        if condExpr.eval(env) != 0 then
          return thenExpr
        else
          return elseExpr
        end
      else
        newobj = ConditionalOp.new
        newobj.add(condExpr)
        newobj.add(thenExpr)
        newobj.add(elseExpr)
        return newobj
      end
    end

    def makeConnection(topmodule)
      @condExpression.makeConnection(topmodule) if @condExpression
      @thenExpression.makeConnection(topmodule) if @thenExpression
      @elseExpression.makeConnection(topmodule) if @elseExpression
    end

    def connectedNet
      connectList = []
      for expr in [@condExpression, @thenExpression, @elseExpression] do
        if expr then
          net = expr.connectedNet 
          if net.is_a?(Array) then
            connectList += net
          elsif net then
            connectList.push(net)
          end
        end
      end
      return connectList
    end

    def propergateGroup(group)
      @condExpression.propergateGroup(group) if @condExpression
      @thenExpression.propergateGroup(group) if @thenExpression
      @elseExpression.propergateGroup(group) if @elseExpression
    end

    def to_vhdl
      "#{vhdl(@thenExpression)} when #{vhdl(@condExpression)} else #{vhdl(@elseExpression)}"
    end

    def clock_event_exist
      @condExpression && @condExpression.clock_event_exist || @thenExpression && @thenExpression.clock_event_exist || @elseExpression && @elseExpression.clock_event_exist
    end

    def duplicate
      newobj = ConditionalOp.new
      newobj.add(@condExpression.duplicate) if @condExpression
      newobj.add(@thenExpression.duplicate) if @thenExpression
      newobj.add(@elseExpression.duplicate) if @elseExpression
      return newobj
    end
  end

  class Parenthesis < Expression
    def addExpression(e)
      @expression = e
    end

    def bitWidth(env)
      @expression.bitWidth(env)
    end

    def validBitMask(env)
      @expression.validBitMask(env)
    end

    def eval(env)
      @expression.eval(env)
    end

    def expand(env)
      expr = @expression.expand(env)
      if expr.is_a?(NumberConstant) then
        return expr
      else
        return Parenthesis.new(expr)
      end
    end

    def makeConnection(topmodule)
      @expression.makeConnection(topmodule) if @expression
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
    end

    def to_s
      "(#{@expression})"
    end

    def to_vhdl
      "(#{vhdl(@expression)})"
    end

    def clock_event_exist
      @expression && @expression.clock_event_exist 
    end

    def duplicate
      newobj = Parenthesis.new
      newobj.add(@expression.duplicate) if @expression
      return newobj
    end
  end

  class BitConcatenation < Expression
    def addExpression(e)
      @expressionList ||= []
      @expressionList.push(e)
    end

    def addRepeatedBitConcatenationElement(e)
      @expressionList ||= []
      @expressionList.push(e)
    end

    def addWireArray(wireArray)
      wireArray.each do |e| 
        add(VariableReference.new(e.name))
      end
    end

    def addRegArray(regArray)
      regArray.each do |e| 
        add(VariableReference.new(e.name))
      end
    end

    def addModulePortArray(modPortArray)
      modPortArray.each do |e| 
        add(VariableReference.new(e.name))
      end
    end

    def expressionList
      @expressionList
    end

    def to_s
      "{#{@expressionList.join(",")}}"
    end

    def to_vhdl
      "#{@expressionList.dup.map!{|e| vhdl(e)}.join(" & ")}"
    end

    def bitWidth(env)
      totalWidth = 0
      @expressionList && @expressionList.each {|e| totalWidth += e.bitWidth(env)}
      return totalWidth
    end

    def validBitMask(env)
      2**bitWidth(env) - 1
    end

    def eval(env)
      shift = 0
      value = 0
      if @expressionList then
        @expressionList.each do |e| 
          result |= (e.eval(env) << shift)
          shift += e.bitWidth(env)
        end
      end
      return value
    end

    def expand(env)
      newobj = BitConcatenation.new
      if @expressionList then
        @expressionList.each do |e| 
          newobj.add(e.expand(env))
        end
      end
      return newobj
    end

    def typeBitWidth(env)
      bitWidth(env)
    end

    def makeConnection(topmodule)
      if @expressionList then
        @expressionList.each do |e| 
          e.makeConnection(topmodule) if e
        end
      end
    end

    def connectedNet
      connectList = []
      if @expressionList then
        @expressionList.each do |expr| 
          if expr then
            net = expr.connectedNet 
            if net.is_a?(Array) then
              connectList += net
            elsif net then
              connectList.push(net)
            end
          end
        end
      end
      return connectList
    end


    def propergateGroup(group)
      if @expressionList then
        @expressionList.each do |e| 
          e.propergateGroup(group) if e
        end
      end
    end

    def clock_event_exist
      false
    end

    def duplicate
      newobj = BitConcatenation.new
      @expressionList.each {|e| newobj.add(e.duplicate)} if @expressionList
      return newobj
    end
  end


  class RepeatedBitConcatenationElement < Expression
    def addExpression(e)
      if !@repeatExpression then
        addRepeatExpression(e)
      else
        addMainExpression(e)
      end
    end

    def addRepeatExpression(e)
        @repeatExpression = e
    end

    def addMainExpression(e)
        @mainExpression = e
    end

    def to_s
      "#{@repeatExpression}{#{@mainExpression}}"
    end

    def to_vhdl
      "(others => #{vhdl(@mainExpression)})"
    end

    def bitWidth(env)
      repeatNum  = @repeatExpression.eval(env)
      width = @mainExpression.bitWidth(env)
      return repeatNum*width
    end

    def validBitMask(env)
      return 2**bitWidth(env) - 1
    end

    def eval(env)
      repeatNum  = @repeatExpression.eval(env)
      width = @mainExpression.bitWidth(env)
      val  = @mainExpression.eval(env)

      shift = 0
      result = 0
      for i in 1..repeatNum do
        result |= (val << shift)
        shift += width
      end

      return result
    end

    def expand(env)
      newobj = RepeatedBitConcatenationElement .new
      newobj.add(@repeatExpression.expand(env))
      newobj.add(@mainExpression.expand(env))
      return newobj
    end

    def makeConnection(topmodule)
      @repeatExpression.makeConnection(topmodule) if @repeatExpression
      @mainExpression.makeConnection(topmodule) if @mainExpression
    end

    def connectedNet
      if @mainExpression then
        net = @mainExpression.connectedNet 
        if net.is_a?(Array) then
          return net
        elsif net then
          return [net]
        end
      end
      return []
    end


    def propergateGroup(group)
      @repeatExpression.propergateGroup(group) if @repeatExpression
      @mainExpression.propergateGroup(group) if @mainExpression
    end

    def duplicate
      newobj = RepeatedBitConcatenationElement .new
      newobj.add(@repeatExpression.duplicate) if @repeatExpression
      newobj.add(@mainExpression.duplicate) if @mainExpression
      return newobj
    end
  end


  class NumberConstant < Expression
    def addVerilogToken(e)
      if e.match?(:number) then
        @text = e.text
        @value = e.value
        @width = e.width
        @sign = e.sign
        @mask = e.mask
        @type = e.number_type
      elsif e.match?(:string) then
        @text = e.text
        @value = 0
        @text.each_byte {|b| @value = ((@value << 8) | b)}
        @width = @text.length * 8
        @sign = nil
        @mask = 2**@width - 1
      end
    end

    def addInteger(e)
      @text = nil
      @value = e
      @width = 32
      @sign = true
      @mask = 0xffffffff
    end

    def addFloat(e)
      @text = e.to_s
      @value = e
      @width = 64
      @sign = true
      @mask = 0xffffffffffffffff
    end

    def text
      @text
    end

    def setText(e)
      @text = e
    end

    def to_s
      if @text then
        @text
      else
        @value.to_s
      end
    end

    def to_vhdl
      if @text then
        @text
      else
        @value.to_s
      end
    end

    def addSymbol(e)
      if e == :integer then
        @type = :integer
      end
    end

    def typeBitWidth(env)
      return @type || @width
    end

    def bitWidth(env)
      return @width
    end

    def validBitMask(env)
      return 2**@width - 1
    end

    def eval(env)
      return @value
    end

    def expand(env)
      return self
    end

    def makeConnection(topmodule)
    end

    def connectedNet
      return nil
    end

    def propergateGroup(group)
    end

    def clock_event_exist
      false
    end

    def duplicate
      self.dup
    end
  end



  class VariableBase < Expression
    include VariableAccess

    def addString(e)
      @name = e
    end

    def addIdentifier(e)
      @name = e.value
      setSourceFileName(e.fileName)
      setSourceLineNumber(e.lineNumber)
    end

    def setName(e)
      @name = e
    end

    def name
      @name
    end

    def clock_event_exist
      false
    end

    def addLibraryName(e)
      @library = e
    end

    def addPackageName(e)
      @package = e
    end

  end


  class VariableReference < VariableBase
    include VariableCommon
    include Connectable
    include Groupable

    def addBitSelector(e)
      addBitSelectorCommon(e)
    end

    def addElementSelector(e)
      addElementSelectorCommon(e)
    end

    def drive?
      false
    end

    def eval(env)
      bitSelector = getBitSelector(env, true)
      if @member_list then
        (found_env,value) = getVariableValue(env, "#{@name}#{vhdl_member_list_string}")
      elsif @elementSelectList then
        element_string = @elementSelectList.map{|e| "[#{e.leftSide.eval(env)}]"}.join
        (found_env,value) = getVariableValue(env, "#{@name}#{element_string}")
      else
        (found_env,value) = getVariableValue(env,@name)
      end
      value = bitSelector.bitSelect(env, value) if bitSelector.is_a?(BitSelector)
      return value
    end

    def expand(env)
      (found_env,value) = getGenvarValue(env,@name,true)
      if value then
        newobj = NumberConstant.new(value)
        newobj.setSourceFileName(sourceFileName)
        newobj.setSourceLineNumber(sourceLineNumber)
        return newobj
      else
        newobj = VariableReference.new(@name)
        bitSelector = getBitSelector(env, true)
        newobj.add(bitSelector.expand(env)) if bitSelector.is_a?(BitSelector)
        if @elementSelectList then
          @elementSelectList.each {|e| newobj.add(e.expand(env))}
        end
        @member_list.each{|member| newobj.add(member.expand(env))} if @member_list
        newobj.add(@attribute.expand(env)) if @attribute
        newobj.setSourceFileName(sourceFileName)
        newobj.setSourceLineNumber(sourceLineNumber)
        return newobj
      end
    end

    def typeBitWidth(env)
      (found_env,vdef) = getVariableDeclaration(env,@name,true)
      if vdef.instance_of?(IntegerDeclaration) || vdef.vhdlDefinedType.is_a?(VhdlIntegerClass) then
        retrun :integer
      else
        return bitWidth(env)
      end
    end

    def propergateGroup(group)
      setGroup(group)
      @bitSelect.propergateGroup(group) if @bitSelect
        if @elementSelectList then
          @elementSelectList.each {|e| e.propergateGroup(group)}
        end
    end

  end

  class FunctionCall < VariableBase
    def copyFrom(e)
      if e.is_a?(VariableReference) then
        @name = e.name
      end
    end

    def addExpression(e)
      @argumentList ||= []
      @argumentList.push(e)
    end

    def addVhdlArgumentMap(e)
      addExpression(e)
    end

    def argumentList
      @argumentList
    end

    def to_s
      "#{@name}(#{@argumentList.join(',')})"
    end

    def vhdl_name
      if @library && @package then
        "#{@library}.#{@package}.#{@name}"
      else
        @name
      end
    end

    def to_vhdl
      "#{vhdl_name}(#{@argumentList.map{|a| vhdl(a)}.join(',')})"
    end

    # TODO: The bit width of a function's return value is evaluated statically in the environment where the function is defined, so functions whose return bit width varies dynamically cannot be computed.

    def bitWidth(env)
      (env,vdef) = getVariableDeclaration(env,@name, true)
      if vdef.is_a?(BuiltInFunction) then
          return vdef.bitWidth(@argumentList, env)
      elsif vdef.is_a?(FunctionBlock) then
          return vdef.bitWidth(env)
      end
      (env,vdef) = getVariableDeclaration(env,@name.downcase, true)
      if vdef.is_a?(BuiltInFunction) then
          return vdef.bitWidth(@argumentList, env)
      else
          raise VerilogFunctionNotFound.new("function '#{to_s}' is not found")
      end
    end

    def validBitMask(env)
      return 2**bitWidth(env) - 1
    end

    def eval(env)
      (found_env, function) = getVariableDeclaration(env,@name,true)
      if function.is_a?(BuiltInFunction) then
          return function.eval(@argumentList, env)
      elsif function.is_a?(FunctionBlock) then
          argList = []
          if @argumentList then
              @argumentList.each {|arg| argList.push(arg.eval(env))}
          end
          return function.eval(argList, env)
      end
      (found_env, function) = getVariableDeclaration(env,@name.downcase,true)
      if function.is_a?(BuiltInFunction) then
          return function.eval(@argumentList, env)
      end
      if flist = env.findVariableByName(/.*/) then
        flist.each do |f|
          STDERR.puts vhdl(f) if f.is_a?(FunctionBlock)
        end
      end
      raise VerilogFunctionNotFound.new("function '#{to_s}' is not found")
    end

    def expand(env)
      newobj = FunctionCall.new(@name)
      if @argumentList then
        @argumentList.each {|a| newobj.add(a.expand(env))}
      end
      return newobj
    end

    def makeConnection(topmodule)
      topmodule.connectFunctionCall(self)
      if @argumentList then
        @argumentList.each do |a| 
          a.makeConnection(topmodule) if a
        end
      end
    end

    def connectedNet
      connectList = []
      if @argumentList then
        @argumentList.each do |a| 
          if a then
            net = a.connectedNet 
            if net.is_a?(Array) then
              connectList += net
            elsif net then
              connectList.push(net)
            end
          end
        end
      end
      return connectList
    end

    def propergateGroup(group)
      if @argumentList then
        @argumentList.each do |a| 
          a.propergateGroup(group) if a
        end
      end
    end

    def clock_event_exist
      @name.casecmp?("rising_edge") || @name.casecmp?("falling_edge")
    end

    def duplicate
      newobj = self.class.new
      newobj.add(@name.dup)
      newobj.add(@library.dup) if @library
      newobj.add(@package.dup) if @package
      @argumentList.each{|arg| newobj.add(arg.duplicate)} if @argumentList
      return newobj
    end
  end


  # Keep the following class distinct from the Expression class

  class BitSelector < VerilogObject
    include BitRangeBase
    include Allow1bitRange
  end

  class ElementSelector < VerilogObject
    include BitRangeBase
    include Allow1bitRange
  end
end
