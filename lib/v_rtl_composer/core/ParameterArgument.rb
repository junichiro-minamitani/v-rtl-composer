# Copyright (c) 2017-2026 Junichiro Minamitani
# Supported by Verification Technology Inc.

module VRtlComposer
  class ParameterArgument < VerilogObject

    def addInteger(v)
      @value = v
    end

    def addFloat(v)
      @value = v
    end

    def setValue(v)
      @value = v
    end

    def value
      @value
    end

    def to_s
      "<ParameterArgument: name=#{@name}, value=#{@value}>"
    end

  end
end
