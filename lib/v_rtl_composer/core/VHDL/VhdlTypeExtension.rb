# Copyright (c) 2017-2026 Junichiro Minamitani
# Supported by Verification Technology Inc.

module VRtlComposer
  module VhdlTypeExtensionModule

    def addVhdlSubTypeSpecifier(e)
      @subtype_specifier = e
    end

    def vhdlTypeName
      @subtype_specifier.vhdlTypeName
    end

    def vhdlDefinedType
      @subtype_specifier
    end

    def setVhdlDefinedType(e)
      @subtype_specifier = e
    end

    def setVhdlBitRange(e)
      @subtype_specifier.setVhdlBitRange(e)
    end

    def expand_VhdlDefinedType(env)
      @subtype_specifier.expand(env)
    end

    def copyVhdlAttribute(e)
      @subtype_specifier = e.vhdlDefinedType
    end

    def vhdlDefinedType_to_vhdl
      vhdl(@subtype_specifier)
    end

    def vhdlTypeString(default_type="std_logic")
      if @subtype_specifier then
        vhdl(@subtype_specifier)
      else
        "#{@bitRange ? "std_logic_vector" : default_type}#{vhdl(@bitRange)}"
      end
    end

    def recordType?
      @subtype_specifier && @subtype_specifier.recordType?
    end

    def enumType?
      @subtype_specifier && @subtype_specifier.enumType?
    end

    def arrayType?
      @subtype_specifier && @subtype_specifier.arrayType?
    end

    def rangeType?
      @subtype_specifier && @subtype_specifier.rangeType?
    end


    def value_type
      @subtype_specifier && @subtype_specifier.value_type
    end


    # array 

    def arrayDimension
      @subtype_specifier && @subtype_specifier.arrayDimension
    end

    def array
      @subtype_specifier && ((ar = @subtype_specifier.array) && ar.last  || nil)  # Supports only 1-dimensional arrays
    end

    def array2
      @subtype_specifier && ((ar = @subtype_specifier.array) && ar[-2]  || nil)  # Supports only 2-dimensional arrays
    end

    # bit range

    def bitRange
      @subtype_specifier && (br = @subtype_specifier.bitRange) && br.first
    end


    def lsb(env=nil)
      @subtype_specifier && @subtype_specifier.lsb(env || parent.evalEnv)
    end

    def msb(env=nil)
      @subtype_specifier && @subtype_specifier.msb(env || parent.evalEnv)
    end

    def bitWidth(env=nil)
      @subtype_specifier && @subtype_specifier.bitWidth(env || parent.evalEnv)
    end

    def bitPattern(env=nil)
      @subtype_specifier && @subtype_specifier.bitPattern(env || parent.evalEnv)
    end

    def validBitMask(env=nil)
      @subtype_specifier && @subtype_specifier.validBitMask(env || parent.evalEnv)
    end

    def valueRange
      @subtype_specifier && @subtype_specifier.valueRange
    end

    # enum

    def enumValueList
      @subtype_specifier && @subtype_specifier.enumValueList || []
    end

    # record

    def getMember(name)
      @subtype_specifier && @subtype_specifier.getMember(name)
    end

    def getRecordMemberString(left,right)
      @subtype_specifier && @subtype_specifier.getRecordMemberString(left,right)
    end

    def getRecordMemberList
      @subtype_specifier && @subtype_specifier.getRecordMemberList
    end

    def expandNameList(env)
      if @subtype_specifier then
        member_list = @subtype_specifier.expandNameList(env)
      else
        member_list = []
      end
      if member_list.empty? then
        return [@name]
      else
        result = []
        result << @name if recordType? || arrayType?
        member_list.each{|member| result.push("#{@name}#{member}")}
        return result
      end
    end

    def getMemberTypeHash(vmod)
      if @subtype_specifier.is_a?(VhdlStdLogic) || @subtype_specifier.is_a?(VhdlIntegerClass) then
        {nil => self}
      else
        @subtype_specifier && @subtype_specifier.getMemberTypeHash(vmod)
      end
    end


  end
end
