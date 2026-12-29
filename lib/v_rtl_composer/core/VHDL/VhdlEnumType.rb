# Copyright (c) 2017-2026 Junichiro Minamitani
# Supported by Verification Technology Inc.

module VRtlComposer
  class VhdlEnumType < VerilogObject
    def addIdentifier(e)
      @enumList ||= []
      @enumList.push(e.value)
    end

    def to_vhdl
      "("+@enumList.join(",")+");"
    end

    def enumValueList
      result = {}
      i = 0
      @enumList.each do |key| 
        result[key] = i
        i += 1
      end
      return result
    end

    def value_type
      nil
    end

    def arrayDimension
      0
    end

    def array(*range_list)
      nil
    end

    def bitRange(*range_list)
      nil
    end

    def lsb(env=nil)
      0
    end

    def msb(env=nil)
      bitWidth(env) - 1
    end

    def bitWidth(env=nil)
      Math.log2(@enumList.length).ceil.to_i
    end

    def bitPattern(env=nil)
      2**bitWidth(env)-1
    end

    def validBitMask(env=nil)
      bitPattern(env)
    end

    def valueRange
      nil
    end

    def expandNameList(env, *range_list)
      return []
    end

    def expand(env)
      return []
    end

    def getMemberTypeHash(vmod)
        self
    end

    def duplicate
      newobj = VhdlEnumType.new
      @enumList.each{|e| newobj.add(e.dup)}
      return newobj
    end

  end
end
