# Copyright (c) 2017-2026 Junichiro Minamitani
# Supported by Verification Technology Inc.

module VRtlComposer
  class VerilogSystemFunction

    def self.getList
      unless @buildInFunctions then
        @buildInFunctions = []

        clog2 = BuiltInFunction.new("$clog2")
        clog2.setFunc(VerilogSystemFunction_clog2.new)
        @buildInFunctions.push(clog2)

        unsigned = BuiltInFunction.new("$unsigned")
        unsigned.setFunc(VerilogSystemFunction_unsigned.new)
        @buildInFunctions.push(unsigned)

        signed = BuiltInFunction.new("$signed")
        signed.setFunc(VerilogSystemFunction_signed.new)
        @buildInFunctions.push(signed)
      end
      @buildInFunctions
    end

  end


  class VerilogSystemFunction_clog2

    def eval(arg,env)
      v = arg[0].eval(env)
      if v > 0 then
        Math.log2(v).ceil.to_i
      else
        0
      end
    end

    def bitWidth(arg,env)
      32
    end

    def typeBitWidth(arg,env)
      bitWidth(arg,env)
    end
  end


  class VerilogSystemFunction_unsigned

    def eval(arg,env)
        arg[0].eval(env)
    end

    def bitWidth(arg,env)
        arg[0].bitWidth(env)
    end

    def typeBitWidth(arg,env)
      bitWidth(arg,env)
    end
  end


  class VerilogSystemFunction_signed

    def eval(arg,env)
        arg[0].eval(env)
    end

    def bitWidth(arg,env)
        arg[0].bitWidth(env)
    end

    def typeBitWidth(arg,env)
      bitWidth(arg,env)
    end
  end
end
