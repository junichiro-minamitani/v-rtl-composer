# Copyright (c) 2017-2026 Junichiro Minamitani
# Supported by Verification Technology Inc.

module VRtlComposer
  class Attribute < VerilogObject
    def addExpression(e)
      @expression = e
    end

    def to_s
      if @expression then
        "(* #{@name} = #{@expression} *)"
      else
        "(* #{@name} *)"
      end
    end
  end
end
