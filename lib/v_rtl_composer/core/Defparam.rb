# Copyright (c) 2017-2026 Junichiro Minamitani
# Supported by Verification Technology Inc.

module VRtlComposer
  class Defparam < VerilogObject
    include Groupable

    def addIdentifier(e)
      @hierarchicalParameterName ||= []
      @hierarchicalParameterName.push(e.value)
    end

    def addString(e)
      raise NoMethodError.new("No method error: #{__method__} for class #{self.class}")
    end

    def setName(e)
      raise NoMethodError.new("No method error: #{__method__} for class #{self.class}")
    end

    def name
      raise NoMethodError.new("No method error: #{__method__} for class #{self.class}")
    end

    def addExpression(e)
      @expression = e
    end

    def expression
      @expression
    end

    def hierarchyDepth
      if @hierarchicalParameterName.is_a?(Array) then
        return @hierarchicalParameterName.length - 1
      else
        return 0
      end

    end

    def instanceName
      @hierarchicalParameterName && @hierarchicalParameterName.first
    end

    def parameterName
      @hierarchicalParameterName && @hierarchicalParameterName.last
    end

    def to_s
      tab("defparam #{@hierarchicalParameterName.join('.')} = #{@expression};")
    end
  end
end
