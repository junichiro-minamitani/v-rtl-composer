# Copyright (c) 2017-2026 Junichiro Minamitani
# Supported by Verification Technology Inc.

module VRtlComposer
  class VerilogException < StandardError
    def initialize(msg="")
      @msg = msg
    end

    def to_s
      return @msg
    end
  end

  class VerilogOpenError < VerilogException
  end

  class VerilogEOFError < VerilogException
  end

  class VerilogNotImplementationYet < VerilogException
  end

  class VerilogImplementationError < VerilogException
  end

  class VerilogFunctionNotFound < VerilogException
  end

  class VerilogSyntaxError < VerilogException
  end

  class VerilogDebugException < VerilogException
  end

  class VerilogNotConstantExpression < VerilogException
  end

  class VerilogCheckDesignError < VerilogException
  end

  class VerilogAbortException < VerilogException
    def initialize(value=nil, msg="")
      @value = value
      @msg = msg
    end

    def to_s
      return "#{self.class.to_s}(#{@value}): #{@msg}"
    end

    def value
      @value
    end
  end
end
