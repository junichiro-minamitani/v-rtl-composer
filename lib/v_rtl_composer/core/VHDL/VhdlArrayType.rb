# Copyright (c) 2017-2026 Junichiro Minamitani
# Supported by Verification Technology Inc.

module VRtlComposer
  class VhdlArrayType < VerilogObject

    def addVhdlSubTypeSpecifier(e)
      @base_type = e
    end

    def addVhdlRangeDefinition(e)
      add_range_defition(e)
    end

    def addVhdlUnspecifiedRange(e)
      add_range_defition(e)
    end

    def add_range_defition(e)
      @range_list ||= []
      @range_list.push(e)
      e.setParent(self)
    end

    def to_vhdl
      "array (%s) of %s;" % [@range_list.dup.map!{|e| vhdl(e)}.join(','), vhdl(@base_type)]
    end

    def value_type
      @base_type.value_type
    end

    # array and bit range

    def arrayDimension
      @range_list.length + @base_type.arrayDimension
    end

    # Supports unconstrained (<>) ranges appearing in the middle of an array type definition chain.

    def get_all_range_list(*caller_range_list)
      caller_range_list_dup = caller_range_list.dup
      result = ((@base_type.array || []) +  @range_list).map{|e| e.is_a?(VhdlRangeDefinition) ? e : caller_range_list_dup.shift}
      result += caller_range_list_dup
      result += @base_type.bitRange if @base_type.bitRange
      result
    end

    def array(*caller_range_list)
      get_all_range_list(*caller_range_list)[0,arrayDimension]
    end

    def bitRange(*caller_range_list)
      get_all_range_list(*caller_range_list)[arrayDimension,1]
    end

    def lsb(env)
      @base_type.lsb(env)
    end

    def msb(env)
      @base_type.msb(env)
    end

    def bitWidth(env)
      @base_type.bitWidth(env)
    end

    def bitPattern(env)
      @base_type.bitPattern(env)
    end

    def validBitMask(env)
      @base_type.validBitMask(env)
    end

    def getMemberTypeHash(vmod)
      self
    end

    def valueRange
      @base_type.valueRange
    end

    # Supports only 1-dimensional arrays

    def expandNameList(env, *caller_range_list)
      member_list = @base_type.expandNameList(env)
      result = []

      if array_range = array(*caller_range_list).flatten.last then
        array_range.range(env).each do |i| 
          if member_list.empty? then
            result.push("[#{i}]")
          else
            member_list.each do |m|
              result.push("[#{i}]#{m}")
            end
          end
        end
      end

      return result
    end

    def expand(env)
      []
    end

    def duplicate
      newobj = VhdlArrayType.new
      @range_list.each{|a| newobj.add(a.duplicate)} if @range_list
      newobj.add(@base_type.duplicate) if @base_type
      return newobj
    end

  end
end
