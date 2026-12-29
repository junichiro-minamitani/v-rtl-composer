# Copyright (c) 2017-2026 Junichiro Minamitani
# Supported by Verification Technology Inc.

module VRtlComposer
  class VhdlType < VhdlBaseClass

    def addVhdlArrayType(e)
      @typeDefinition = e
      e.setParent(self)
    end

    def addVhdlRecordType(e)
      @typeDefinition = e
      e.setParent(self)
    end

    def addVhdlRangeType(e)
      @typeDefinition = e
      e.setParent(self)
    end

    def addVhdlEnumType(e)
      @typeDefinition = e
      e.setParent(self)
    end

    def enumType?
      @typeDefinition.is_a?(VhdlEnumType)
    end

    def recordType?
      @typeDefinition.is_a?(VhdlRecordType)
    end

    def arrayType?
      @typeDefinition.is_a?(VhdlArrayType)
    end

    def rangeType?
      @typeDefinition.is_a?(VhdlRangeType)
    end

    def value_type
      @typeDefinition.value_type
    end

    # array and bit range

    def arrayDimension
      @typeDefinition.arrayDimension
    end

    def array(*range_list)
      @typeDefinition.array(*range_list)
    end

    def bitRange(*range_list)
      @typeDefinition.bitRange(*range_list)
    end

    def lsb(env)
      @typeDefinition.lsb(env)
    end

    def msb(env)
      @typeDefinition.msb(env)
    end

    def bitWidth(env)
      @typeDefinition.bitWidth(env)
    end

    def bitPattern(env)
      @typeDefinition.bitPattern(env)
    end

    def validBitMask(env)
      @typeDefinition.validBitMask(env)
    end

    # record

    def getMember(name)
      @typeDefinition.getMember(name)
    end

    def getRecordMemberString(left,right)
      @typeDefinition.getRecordMemberString(left,right)
    end

    def getRecordMemberList
      @typeDefinition.getRecordMemberList
    end

    def enumValueList
      @typeDefinition.enumValueList
    end

    def range_type
      @typeDefinition.range_type
    end


    def expandNameList(env, *range_list)
      @typeDefinition.expandNameList(env, *range_list)
    end

    def expand(env)
      newobj = self.class.new(@name)
      newobj.add(@typeDefinition.expand(env)) if @typeDefinition
      return [newobj]
    end

    def to_vhdl
      definition = vhdl(@typeDefinition)
      if definition.is_a?(Array) then
        text = []
        text.push(tab("type\t%-32s is\t%s" % [@name, definition[0]]))
        definition.shift
        text += definition
        return text
      else
        tab("type\t%-32s is\t%s" % [@name, definition])
      end
    end

    def getMemberTypeHash(vmod)
      @typeDefinition.getMemberTypeHash(vmod)
    end

    def duplicate
      newobj = VhdlType.new(@name.dup)
      newobj.add(@typeDefinition) if @typeDefinition
      return newobj
    end

  end
end
