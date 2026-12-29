# Copyright (c) 2017-2026 Junichiro Minamitani
# Supported by Verification Technology Inc.


module VRtlComposer
  class VhdlRecordType < VerilogObject
    def addVhdlRecordEntry(e)
      @memberHash ||= {}
      @memberHash[e.name] = e
      e.setParent(self)
    end

    def to_vhdl
      text = []
      text.push(tab("record"))
      incIndentLevel
      getRecordMemberList.each {|entry| text.push(tab(vhdl(entry)))}
      decIndentLevel
      text.push(tab("end record;"))
      return text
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
      unless @total_bit_width then
          bw = 0
          getRecordMemberList.each do |member|
            member.setLsbOffset(bw)
            bw += member.bitWidth(env)
          end
          @total_bit_width = bw
      end
      return @total_bit_width
    end

    def getMember(name)
      @memberHash[name]
    end


    def getRecordMemberString(left,right)
      result = []
      width = (left - right).abs + 1
      if @total_bit_width > width then
        if right < left then
          range = Range.new(right,left)
        else
          range = Range.new(left,right)
        end
        @memberHash.each do |member_name, member_obj|
          if range.include?(member_obj.lsbOffset) then
            result.push(member_name)
          end
        end
      end
      result
    end

    def validBitMask(env=nil)
      2 ** bitWidth(env) - 1
    end

    def expandNameList(env)
      result = []
      getRecordMemberList.each {|m| result += m.expandNameList(env)}
      return result
    end

    def expand(env)
      []
    end

    def getRecordMemberList
      @memberHash && @memberHash.values || {}
    end

    def getMemberTypeHash(vmod)
      result = {}
      if @memberHash then
        @memberHash.each do |member_name, member|
          result[member_name] = member.getMemberTypeHash(vmod)
        end
      end
      return result
    end

    def duplicate
      newobj = VhdlRecordType.new
      @memberHash.values.each{|v| newobj.add(v.duplicate)} if @memberHash
      return newobj
    end
  end

  class VhdlRecordEntry < VerilogObject

    def addVhdlSubTypeSpecifier(e)
      @subtype_specifier = e
    end

    def vhdlDefinedType
      @subtype_specifier
    end

    def value_type
      @subtype_specifier.value_type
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


    def arrayDimension
      @subtype_specifier.arrayDimension
    end

    def array(*range_list)
      @subtype_specifier.array(*range_list)
    end

    def bitRange(*range_list)
      @subtype_specifier.bitRange(*range_list)
    end

    def lsb(env)
      @subtype_specifier.lsb(env)
    end

    def msb(env)
      @subtype_specifier.msb(env)
    end

    def bitWidth(env)
      @subtype_specifier.bitWidth(env)
    end

    def bitPattern(env)
      @subtype_specifier.bitPattern(env)
    end

    def valueRange
      @subtype_specifier.valueRange
    end

    def setLsbOffset(lsb)
      @lsb_offset = lsb
    end

    def lsbOffset
      @lsb_offset
    end

    def validBitMask(env)
      unless @lsb_offset then
        @parent.bitWidth(env)
      end
      bitPattern(env) << @lsb_offset
    end


    def expandNameList(env, *range_list)
      member_list = @subtype_specifier.expandNameList(env, *range_list)
      result = []
      unless member_list.nil? then
        member_list.each {|member| result.push(".#{@name}#{member}")}
      else
        result.push(".#{@name}")
      end
      return result
    end

    def expand(env)
      newobj = self.class.new(@name)
      newobs.setLsbOffset(@lsb_offset)
      newobj.add(@subtype_specifier.expand(env)) if @subtype_specifier
      return [newobj]
    end

    def getMemberTypeHash(vmod)
      @subtype_specifier.getMemberTypeHash(vmod)
    end


    def to_vhdl
      "%-32s:\t%s;" % [@name, vhdl(@subtype_specifier)]
    end

    def duplicate
      newobj = VhdlRecordEntry.new(@name.dup)
      newobj.add(@subtype_specifier.duplicate) if @subtype_specifier
      newobj.setLsbOffset(@lsb_offset.dup) if @lsb_offset
      return newobj
    end

  end
end
