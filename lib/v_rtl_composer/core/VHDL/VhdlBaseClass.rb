# Copyright (c) 2017-2026 Junichiro Minamitani
# Supported by Verification Technology Inc.

module VRtlComposer
  class VhdlTypeName < VerilogObject
    def addString(e)
      @name = e
    end

    def to_s
      @name
    end

    def to_vhdl
      @name
    end
  end

  class VhdlDefinedType 
    def self.create
      @@current_type_data = VhdlDefinedType.new
    end

    def self.register(e)
      @@current_type_data.addType(e)
    end

    def self.find(findPattern)
      @@current_type_data.findTypeByName(findPattern)
    end

    def addType(e)
      @typeHashByName ||= {}
      @typeHashByName[e.name.downcase] = e
    end

    def findTypeByName(findPattern)
      @typeHashByName ||= {}
      if findPattern.is_a?(String) then
        return @typeHashByName[findPattern.downcase]
      elsif findPattern.is_a?(Regexp) then
        unless findPattern.casefold? then
          raise VhdlImplementationError.new("#{self.class}.find() Regexp must have 'i' option in VHDL")
        end
        result = []
        @typeHashByName.each do |name, obj|
          if findPattern =~ name then
            result.push(obj)
          end
        end
        return result
      else
        raise VhdlImplementationError.new("#{self}.find() argument type must be String or Regexp")
      end
    end

  end

  class VhdlBaseClass < VerilogObject

    def recordType?
      nil
    end

    def enumType?
      nil
    end

    def arrayType?
      nil
    end

    def rangeType?
      nil
    end

    def valueType
      nil
    end

    def value_type
      :bit_vector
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

    def lsb(env)
      0
    end

    def msb(env)
      0
    end

    def bitWidth(env)
      1
    end

    def bitPattern(env)
      1
    end

    def validBitMask(env)
      1
    end

    def valueRange
      nil
    end

    def getMemberTypeHash(vmod)
      self
    end

    def to_vhdl
      @name
    end

    def to_s
      to_vhdl
    end

    def expandNameList(env, *range_list)
      []
    end

    def duplicate
      self
    end
  end

  class VhdlIntegerClass < VhdlBaseClass

    def value_type
      :value_range
    end

    def msb(env)
      31
    end

    def bitWidth(env)
      32
    end

    def bitPattern(env)
      0xffffffff
    end

    def validBitMask(env)
      0xffffffff
    end
  end


  class VhdlStdLogic < VhdlBaseClass
  end

  class VhdlStdLogicVector < VhdlStdLogic

    def arrayDimension
      0
    end

    def array(*range_list)
      nil
    end

    def bitRange(*range_list)
      range_list
    end

    def lsb(env)
      raise NoMethodError.new("No method error: #{__method__} for class #{self.class}")
    end

    def msb(env)
      raise NoMethodError.new("No method error: #{__method__} for class #{self.class}")
    end

    def bitWidth(env)
      raise NoMethodError.new("No method error: #{__method__} for class #{self.class}")
    end

    def bitPattern(env)
      raise NoMethodError.new("No method error: #{__method__} for class #{self.class}")
    end

    def validBitMask(env)
      raise NoMethodError.new("No method error: #{__method__} for class #{self.class}")
    end

  end

  class VhdlBit < VhdlStdLogic
  end

  class VhdlBitVector < VhdlStdLogicVector
  end
end
