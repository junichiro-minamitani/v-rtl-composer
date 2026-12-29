# Copyright (c) 2017-2026 Junichiro Minamitani
# Supported by Verification Technology Inc.

module VRtlComposer
  class HierarchicalInstance
    def self.setSeparator(sep)
      @@separator = sep
    end

    def initialize(hierInstString)
      @@separator ||= "/"
      if hierInstString.is_a?(String) then
        @value = hierInstString.split(@@separator)
      elsif hierInstString.is_a?(Array) then
        @value = hierInstString
      else
        raise VerilogImplementationError.new("#{self.class}.new: wrong argument type #{hierInstString.class}")
      end
    end

    def empty?
      @value && @value.empty?
    end

    def targetInstance?
      @value.length == 1
    end

    def length
      @value.length
    end

    def first
      @value.first
    end

    def rest
      HierarchicalInstance.new(@value[1..-1])
    end

    def parent
      HierarchicalInstance.new(@value[0..-2])
    end

    def shift
      @value.shift
    end

    def each(&block)
      if block then
        @value.each{|inst| block.call(inst)}
      end
    end

    def to_s
      @value.join(@@separator)
    end

    def findInstance(vmod)
      inst = nil
      @value.each do |instName|
        inst = vmod.findInstanceByName(instName)
        vmod = inst.moduleRef if inst

        unless inst then
          raise VerilogImplementationError.new("Instance '#{instName}' not found in module '#{vmod.name}'")
        end
        unless vmod then
          raise VerilogImplementationError.new("module '#{inst.moduleName}' definition not found")
        end
      end
      return inst
    end

  end
end
