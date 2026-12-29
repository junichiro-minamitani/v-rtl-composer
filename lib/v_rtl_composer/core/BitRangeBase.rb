# Copyright (c) 2017-2026 Junichiro Minamitani
# Supported by Verification Technology Inc.

module VRtlComposer
  module BitRangeBase

    def addExpression(e)
      if !@leftSide then
        addLeftSideExpression(e)
      else
        addRightSideExpression(e)
      end
    end

    def addLeftSideExpression(e)
        @leftSide = e
    end

    def addRightSideExpression(e)
        @rightSide = e
    end

    def addVerilogToken(e)
      addSeparatorSymbol(e.value)
    end

    def addSymbol(e)
      addSeparatorSymbol(e)
    end

    def addSeparatorSymbol(e)
      if e == :":" || e == :"+:" || e == :"-:" || e == :to || e == :downto then
        @separator = e
      end
    end

    def leftSide(env=nil)
      @leftSide
    end

    def separator
      @separator
    end

    def rightSide(env=nil)
      @rightSide
    end

    def addBitRangeBase(e)
      add(e.leftSide)  if e.leftSide
      add(e.separator) if e.separator
      add(e.rightSide) if e.rightSide
    end

    def addBitRangeDefinition(e)
      addBitRangeBase(e)
    end

    def addBitSelector(e)
      addBitRangeBase(e)
    end

    def addElementSelector(e)
      addBitRangeBase(e)
    end

    def addVhdlRangeDefinition(e)
      addBitRangeBase(e)
    end

    def to_s
      if @separator == :downto || @separator == :to then
        sep = ":"
      else
        sep = @separator
      end
      "[#{@leftSide}#{sep}#{@rightSide}]"
    end

    def copyTo(newobj)
      newobj.add(@separator)
      newobj.add(@leftSide)
      newobj.add(@rightSide)
      return newobj
    end

    def toConstant(env)
      if @leftSide then
        left = @leftSide.eval(env) 
        if left.is_a?(Integer) then
          @leftSide = NumberConstant.new(left, :integer)
        else
          raise VerilogNotConstantExpression.new(to_s)
        end
      end
      if @rightSide then
        right = @rightSide.eval(env) 
        if right.is_a?(Integer) then
          @rightSide = NumberConstant.new(right, :integer)
        else
          raise VerilogNotConstantExpression.new(to_s)
        end
      end
    end

    ## Return the bit width as an integer value

    def bitWidth(env)
      if @leftSide then
        left = @leftSide.eval(env)

        if left.is_a?(Integer)
            unless @rightSide then
              return 1
            end
            right = @rightSide.eval(env) 

            case @separator
            when :":", :downto, :to
              return (left - right).abs + 1

            when :"+:", :"-:"
              return right

            when nil
              if self.is_a?(Allow1bitRange) then
                return 1
              else
                raise VerilogImplementationError.new("'#{to_s}' illegal separator")
              end

            else
              raise VerilogImplementationError.new("'#{to_s}' illegal separator")
            end
        else
          return left.bitWidth(env)
        end
      else
        raise VerilogImplementationError.new("'#{to_s}' illegal bit range format")
      end
    end


    ## Least significant bit (LSB)

    def lsb(env)
      if @leftSide then
        left = @leftSide.eval(env)
        if left.is_a?(Integer) then
            if @rightSide then
              right = @rightSide.eval(env) 
            else
              right = left
            end

            if @separator == :"-:" then
              right = left - right + 1
            elsif @separator == :"+:" then
              right = left + right - 1
            end

            if right > left then
              tmp = left
              left = right
              right = tmp
            end

            return right
        else
          left.lsb(env)
        end
      else
        raise VerilogImplementationError.new("'#{to_s}' illegal bit range format")
      end
    end

    ## Most significant bit (MSB)

    def msb(env)
      if @leftSide then
        left = @leftSide.eval(env)
        if left.is_a?(Integer) then
            if @rightSide then
              right = @rightSide.eval(env) 
            else
              right = left
            end

            if @separator == :"-:" then
              right = left - right + 1
            elsif @separator == :"+:" then
              right = left + right - 1
            end

            if right > left then
              tmp = left
              left = right
              right = tmp
            end

            return left
        else
          left.msb(env)
        end
      else
        raise VerilogImplementationError.new("'#{to_s}' illegal bit range format")
      end
    end

    ## Return true when the left bound is greater than or equal to the right bound

    def leftBig?(env)
        left = @leftSide.eval(env)
        if @rightSide then
          right = @rightSide.eval(env) 
        else
          right = left
        end

        return left >= right
    end

    ## Represent the bit width as a bit pattern (bit mask)

    def bitPattern(env)
      bw = bitWidth(env)
      return bw && (2 ** bw - 1)
    end

    ## Bit mask indicating valid bit positions (LSB fixed at right end: little-endian style)

    def validBitMask(env)
      return bitPattern(env) << lsb(env)
    end


    ## Mask the argument value and return it aligned to the LSB
    ## When left bound == LSB, the following limitations apply:
    ##    (1) Assumes a 32-bit width for calculation (only used for constant evaluation, so likely fine)
    ##    (2) Indexed part-select ranges (+:, -:) will likely not evaluate numerically as expected

    def bitSelect(env, value)
      return (value >> lsb(env)) & bitPattern(env)
    end

    def conv_number(e)
      if e.is_a?(Integer) then
        NumberConstant.new(e, :integer)
      else
        e
      end
    end

   def expand(env)
      newobj = self.class.new
      newobj.add(@separator) if @separator
      newobj.add(conv_number(@leftSide.expand(env))) if @leftSide
      newobj.add(conv_number(@rightSide.expand(env))) if @rightSide
      return newobj
   end

   def duplicate
      newobj = self.class.new
      newobj.add(@separator) if @separator
      newobj.add(@leftSide.duplicate) if @leftSide
      newobj.add(@rightSide.duplicate) if @rightSide
      return newobj
   end

   def range(env)
     if @leftSide && @rightSide && @separator == :":" then
       left = @leftSide.eval(env)
       right = @rightSide.eval(env)
       if right < left then
         return Range.new(right,left)
       else
         return Range.new(left,right)
       end
     else
       raise VerilogImplementationError.new("'#{to_s}' illegal array range format")
     end
   end

   def index(env)
     if @leftSide && !@rightSide && @separator != :":" then
       return @leftSide.eval(env)
     else
       raise VerilogImplementationError.new("'#{to_s}' illegal array index format")
     end
   end

   def propergateGroup(group)
      @leftSide.propergateGroup(group) if @leftSide
      @rightSide.propergateGroup(group) if @rightSide
   end

    def vhdl_notation
      left = @leftSide
      right = @rightSide

      case @separator
      when :":"
        if left.is_a?(NumberConstant) && right.is_a?(NumberConstant) then
          if left.eval(nil) > right.eval(nil) then
            sep = "downto"
          else
            sep = "to"
          end
        else
          sep = "downto"
        end
      when :"+:"
        left = BinaryOp.new(:"+", left, BinaryOp.new(:"-", right ,NumberConstant.new(1)))
        sep = "downto"
      when :"-:"
        right = BinaryOp.new(:"-", left, Parenthesis.new(BinaryOp.new(:"-", right ,NumberConstant.new(1))))
        sep = "downto"
      else
        sep = @separator
      end

      if sep then
        sep = " #{sep} "
      else
        sep = ""
      end

      "#{vhdl(left)}#{sep}#{vhdl(right)}"
    end

    def to_vhdl
      "(#{vhdl_notation})"
    end
  end

  module Allow1bitRange
  end
end
