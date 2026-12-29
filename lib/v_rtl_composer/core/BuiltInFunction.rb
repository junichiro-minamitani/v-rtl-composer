# Copyright (c) 2017-2026 Junichiro Minamitani
# Supported by Verification Technology Inc.

module VRtlComposer
  class BuiltInFunction < FunctionBlock

    def setFunc(func)
      @func = func
    end

    def bitWidth(argList, env)
      if @func then
        return @func.bitWidth(argList, env)
      else
        raise VerilogImplementationError.new("bitWidth() of built-in-function #{@name} is not defined")
      end
    end

    def validBitMask(env)
      return 2**bitWidth(env) - 1
    end

    def eval(argList, env)
      if @func then
        return @func.eval(argList, env)
      else
        raise VerilogImplementationError.new("eval() of built-in-function #{@name} is not defined")
      end
    end


    def to_s
      "<Built-in-function: #{@name}>"
    end

    def duplicate
      self
    end
  end
end
