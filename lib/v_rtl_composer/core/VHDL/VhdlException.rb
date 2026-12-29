# Copyright (c) 2017-2026 Junichiro Minamitani
# Supported by Verification Technology Inc.

module VRtlComposer
  class VhdlException < StandardError
    def initialize(msg="")
      @msg = msg
    end

    def to_s
      return @msg
    end
  end

  class VhdlOpenError < VhdlException
  end

  class VhdlEOFError < VhdlException
  end

  class VhdlImplementationError < VhdlException
  end

  class VhdlSyntaxError < VhdlException
  end

  class VhdlAbortException < VhdlException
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
