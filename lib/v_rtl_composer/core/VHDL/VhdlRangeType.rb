# Copyright (c) 2017-2026 Junichiro Minamitani
# Supported by Verification Technology Inc.

module VRtlComposer
  class VhdlRangeType < VerilogObject

    def addVhdlTypeName(e)
      @base_type = VhdlDefinedType.find(e.name)  # TODO: Acceptable as is since this is only used during VHDL parsing
      unless @base_type then
        printError("type '#{e.name}' is not defined, that is used at line #{e.sourceLineNumber} in file '#{e.sourceFileName}'")
      end
    end

    def addVhdlValueRange(e)
      @valueRange = e
    end

    def to_vhdl
     "#{vhdl(@base_type)} #{vhdl(@valueRange)};"
    end

    def value_type
      :value_range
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
      @valueRange.bitWidth(env)
    end

    def validBitMask(env=nil)
      bitWidth(env)
    end

    def valueRange
      @valueRange
    end

    def expandNameList(env, *range_list)
      []
    end

    def getMemberTypeHash(vmod)
      if @valueRange then
        self
      elsif @base_type then
        @base_type.getMemberTypeHash(vmod)
      else
        self
      end
    end

    def set_base_type(e)
      @base_type = e
    end

    def duplicate
      newobj = VhdlRangeType.new
      newobj.set_base_type(@base_type)
      newobj.add(@valueRange)
      return newobj
    end
  end
end
