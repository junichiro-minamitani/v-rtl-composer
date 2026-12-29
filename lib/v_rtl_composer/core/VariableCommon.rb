# Copyright (c) 2017-2026 Junichiro Minamitani
# Supported by Verification Technology Inc.

## Common module for variables (VariableReference, LhsVariable)

module VRtlComposer
  module VariableCommon

    def addBitSelectorCommon(e)
      @bitSelect = e
    end

    def addElementSelectorCommon(e)
      @elementSelectList ||= []
      @elementSelectList.push(e)
    end


    def bitSelector
      @bitSelect
    end

    def elementSelector
      @elementSelectList
    end

    def getBitSelector(env, no_error=nil)
      if @bitSelect then
        return @bitSelect
      else
        (found_env,vdef) = getVariableDeclaration(env,@name, no_error)

        if vdef then
          if @elementSelectList then
            if @elementSelectList.length > vdef.arrayDimension then
              @bitSelect = BitSelector.new(@elementSelectList.pop)
              @elementSelectList = nil if @elementSelectList.length == 0
              return @bitSelect
            end
            return vdef
  #         return nil
          end
          if @member then
            return vdef.getMember(@member.name)
          else
            return vdef
          end
        elsif !no_error
          raise VerilogImplementationError.new("Variable '#{@name}' is not declared")
        else
          return nil
        end
      end
    end

    def msb(env)
      return getBitSelector(env).msb(env)
    end

    def lsb(env)
      return getBitSelector(env).lsb(env)
    end

    def bitWidth(env)
      return getBitSelector(env).bitWidth(env)
    end

    def validBitMask(env)
      begin
        return getBitSelector(env).validBitMask(env)

      rescue VerilogNotConstantExpression
        if self.is_a?(LhsVariable) then
          accessType = "Assignment to variable"
        else
          accessType = "Variable reference"
        end
        printInfo("#{accessType} '#{to_s}': bit index is not constant, assume full bit access")
        (found_env,vdef) = getVariableDeclaration(env,@name)
        return vdef.validBitMask(env)
      end
    end

    def addVhdlMember(e)
      @member_list ||= []
      @member_list.push(e)
    end

    def addExpression(e)
      addVhdlMember(e) if e.is_a?(VhdlMember)
    end

    def member
      @member_list.last
    end

    def member_list_string
      @member_list && ".#{@member_list.join('.')}"
    end

    def element_selector_string
      @elementSelectList && @elementSelectList.join
    end

    def to_s
      "#{@name}#{member_list_string}#{element_selector_string}#{@bitSelect}"
    end

    def vhdl_member_list_string
      @member_list && ".#{@member_list.map{|m| vhdl(m)}.join('.')}"
    end

    def vhdl_element_selector_string
      @elementSelectList && "(#{@elementSelectList.map{|s| s.vhdl_notation}.join(',')})"
    end

    def vhdl_name
      if @library && @package then
        "#{@library}.#{@package}.#{@name}"
      else
        @name
      end
    end

    def to_vhdl
      "#{vhdl_name}#{vhdl_member_list_string}#{vhdl_element_selector_string}#{vhdl(@bitSelect)}"
    end

    def duplicate
      newobj = self.class.new
      newobj.add(@library.dup) if @library
      newobj.add(@package.dup) if @package
      newobj.add(@name.dup)
      newobj.add(@bitSelect.duplicate) if @bitSelect
      @member_list.each{|m| newobj.add(m.duplicate)} if @member_list
      @elementSelectList.each{|e| newobj.add(e.duplicate)} if @elementSelectList
      return newobj
    end

  end
end
