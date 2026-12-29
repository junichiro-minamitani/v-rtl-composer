# Copyright (c) 2017-2026 Junichiro Minamitani
# Supported by Verification Technology Inc.

module VRtlComposer
  class SystemCException < StandardError
    def initialize(msg="")
      @msg = msg
    end

    def to_s
      return @msg
    end
  end

  class SystemCOpenError < SystemCException
  end

  class SystemCEOFError < SystemCException
  end

  class SystemCNotImplementationYet < SystemCException
  end

  class SystemCImplementationError < SystemCException
  end

  class SystemCFunctionNotFound < SystemCException
  end

  class SystemCSyntaxError < SystemCException
  end

  class SystemCDebugException < SystemCException
  end

  class SystemCNotConstantExpression < SystemCException
  end

  class SystemCCheckDesignError < SystemCException
  end

  class SystemCAbortException < SystemCException
    def initialize(status=nil, msg="")
      @status = status
      @msg = msg
    end

    def to_s
      return "#{self.class.to_s}(#{@status}): #{@msg}"
    end

    def status
      @status
    end
  end
end
