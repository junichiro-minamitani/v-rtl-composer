# Copyright (c) 2017-2026 Junichiro Minamitani
# Supported by Verification Technology Inc.

module VRtlComposer
  class VhdlSubtype < VhdlBaseClass

    def addVhdlSubTypeSpecifier(e)
      @subtype_specifier = e
    end

    def subTypeSpecifier
      @subtype_specifier
    end

    def to_vhdl
      tab("subtype\t%-32sis\t%s;" % [@name,vhdl(@subtype_specifier)])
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

    def validBitMask(env)
      @subtype_specifier.validBitMask(env)
    end

    def getMember(name)
      recordType? && @subtype_specifier.getMember(name)
    end

    def expandNameList(env, *range_list)
      @subtype_specifier.expandNameList(env, *range_list)
    end

    def expand(env)
      newobj = self.class.new(@name)
      newobj.add(@subtype_specifier.expand(env)) if @subtype_specifier
      return [newobj]
    end

    def getMemberTypeHash(vmod)
      @subtype_specifier.getMemberTypeHash(vmod)
    end

    def duplicate
      newobj = VhdlSubtype.new(@name.dup)
      newobj.add(@subtype_specifier.duplicate) if @subtype_specifier
      return newobj
    end

  end



  class VhdlSubTypeSpecifier < VhdlBaseClass

    def addIdentifier(e)
      raise NoMethodError.new("No method error: #{__method__} for class #{self.class}")
    end

    def addVhdlTypeName(e)
      @base_type = VhdlDefinedType.find(e.name)  # TODO: Acceptable as is since this is only used during VHDL parsing
      unless @base_type then
        @unkown_type_name = e.name
        printError("type '#{e.name}' is not defined, that is used at line #{e.sourceLineNumber} in file '#{e.sourceFileName}'")
      end
    end

    def addVhdlDefinedType(e)
      @base_type = e
    end

    def addLibraryName(e)
      @library = e.value
    end

    def addPackageName(e)
      @package = e.value
    end

    def addVhdlRangeDefinition(e)
      @range_list ||= []
      @range_list.push(e)
      e.setParent(self)
    end

    def addVhdlValueRange(e)
      @value_range = e
      e.setParent(self)
    end


    def vhdlDefinedType
      @base_type or raise VerilogImplementationError.new("unknown type : #{@unkown_type_name}")
    end

    def vhdlTypeName
      vhdlDefinedType.name
    end

    def setVhdlBitRange(e)
      addVhdlRangeDefinition(e) if e
    end


    def expand_VhdlDefinedType(env)
      new_obj = VhdlSubTypeSpecifier.new(VhdlTypeName.new(vhdlTypeName), @range_list, @value_range)
      new_obj.setSourceFileName(sourceFileName)
      new_obj.setSourceLineNumber(sourceLineNumber)
      new_obj
    end

    def range_string
      @range_list && "(#{@range_list.map{|e| vhdl(e)}.join(',')})"
    end

    def value_range_string
      @value_range && " #{vhdl(@value_range)}"
    end

    def to_vhdl
      if @library && @package then
        "#{@library}.#{@package}.#{vhdlTypeName}#{range_string}#{value_range_string}"
      else
        "#{vhdlTypeName}#{range_string}#{value_range_string}"
      end
    end

    def value_type
      vhdlDefinedType.value_type
    end

    def recordType?
      vhdlDefinedType.recordType?
    end

    def enumType?
      vhdlDefinedType.enumType?
    end

    def arrayType?
      vhdlDefinedType.arrayType?
    end

    def rangeType?
      vhdlDefinedType.rangeType?
    end


    def arrayDimension
      vhdlDefinedType.arrayDimension
    end

    def array(*arg_list)
      arg_list += @range_list if @range_list
      vhdlDefinedType.array(*arg_list)
    end

    def bitRange(*arg_list)
      arg_list += @range_list if @range_list
      vhdlDefinedType.bitRange(*arg_list)
    end

    def get_bit_range
      @range_list && (bw = bitRange) && bw.first || vhdlDefinedType
    end

    def lsb(env)
      get_bit_range.lsb(env)
    end

    def msb(env)
      get_bit_range.msb(env)
    end

    def bitWidth(env)
      get_bit_range.bitWidth(env)
    end

    def bitPattern(env)
      get_bit_range.bitPattern(env)
    end

    def validBitMask(env)
      get_bit_range.validBitMask(env)
    end

    def valueRange
      @value_range || vhdlDefinedType.valueRange
    end

    def getMember(name)
      recordType? && @base_type.getMember(name)
    end

    def expandNameList(env, *caller_range_list)
      caller_range_list += @range_list if @range_list
      vhdlDefinedType.expandNameList(env, *caller_range_list )
    end

    def getMemberTypeHash(vmod)
      if @value_range || @range_list then
        self
      elsif vtype = vmod.findVhdlTypeByName(vhdlTypeName) then
        vtype.getMemberTypeHash(vmod)
      else
        printWarning("VhdlSubTypeSpecifier, cannot find #{vhdlTypeName}")
        self
      end
    end

    def getRecordMemberString(left,right)
      @base_type.is_a?(VhdlRecordType) && @base_type.getRecordMemberString(left,right) || []
    end

    def duplicate
      newobj = VhdlSubTypeSpecifier.new
      newobj.addVhdlDefinedType(@base_type.duplicate) if @base_type
      @range_list.each{|r| newobj.add(r.duplicate)} if @range_list
      newobj.add(@value_range.duplicate) if @value_range
      newobj.add(@library.dup) if @library
      newobj.add(@package.dup) if @package
      return newobj
    end

  end
end
