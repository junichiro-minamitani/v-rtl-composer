# Copyright (c) 2017-2026 Junichiro Minamitani
# Supported by Verification Technology Inc.

module VRtlComposer
  class VhdlSignal < VariableDeclaration #Logic
    include VhdlTypeExtensionModule

    def addExpressionInDeclaration(e)
      @expression = e
      e.setParent(self)
    end

    def expression
      @expression
    end

    def signed
      nil
    end


    def addInstancePort(port)
      add(port.name)
      @signed = port.signed
      setVhdlDefinedType(port.vhdlDefinedType)
      setVhdlBitRange(port.bitRange) unless port.vhdlDefinedType &&  port.vhdlDefinedType.bitRange 
    end

    def addModulePort(port)
      add(port.name)
      @signed = port.signed
      setVhdlDefinedType(port.vhdlDefinedType)
      setVhdlBitRange(port.bitRange) unless port.vhdlDefinedType && port.vhdlDefinedType.bitRange
    end


    def dup
      self.class.new(@name,@signed,@bitRange,@array,@expression,vhdlDefinedType)
    end

    def makeConnection(topmodule)
      if @expression.is_a?(ExpressionInDeclaration) then
        if net = topmodule.findConnectionByName(@name) then
            net.connect(@expression)
            @expression.setProceduralAssignment
            @expression.makeConnection(topmodule) 
        else
          raise VerilogImplementationError.new("Connection '#{@name}' is not found")
        end
      end
      if bitRange then
        bitRange.makeConnection(topmodule)
      end
    end


    def eval(env)
    end


    def expand(env)
      newobj = self.class.new(@name)
      newobj.add(@signed) if @signed
      mewobj.add(expand_VhdlDefinedType(env))
      newobj.add(@expression.expand(env)) if @expression
      newobj.setSourceFileName(sourceFileName)
      newobj.setSourceLineNumber(sourceLineNumber)
      return [newobj]
    end

    def duplicate
      newobj = self.class.new(@name.dup)
      newobj.add(@signed) if @signed
      newobj.add(vhdlDefinedType.duplicate) if vhdlDefinedType
      newobj.add(@expression.duplicate) if @expression
      newobj.setSourceFileName(sourceFileName)
      newobj.setSourceLineNumber(sourceLineNumber)
      return newobj
    end


    def to_s
      to_vhdl
    end

    def declaration_string
      "%-32s: %s%s" % [@name, vhdlDefinedType_to_vhdl, vhdl(@expression)]
    end

    def to_vhdl
      tab("signal\t#{declaration_string}")
    end
  end

  class VhdlVariable < VhdlSignal
    def to_vhdl
      tab("#{vhdl(@shared)}variable\t#{declaration_string}")
    end

    def addVhdlSharedVariable(e)
      @shared = e
    end

    def duplicate
      newobj = super
      newobj.add(@shared) if @shared
      return newobj
    end
  end

  class VhdlConstant < VhdlVariable

    def to_vhdl
      tab("constant\t#{declaration_string}")
    end
  end

  class VhdlFileDeclaration < VerilogObject
    def addVhdlTypeName(e)
      @vhdlDefinedType = VhdlDefinedType.find(e.name)  # TODO: Acceptable as is since this is only used during VHDL parsing
    end

    def vhdlTypeName
      @vhdlTypeName
    end

    def vhdlDefinedType
      @vhdlDefinedType
    end

    def set_vhdlDefinedType(e)
      @vhdlTypeName = e
    end

    def addString(e)
      @param_list ||= []
      unless @name then
        @name = e
      else
        @param_list << e
      end
    end

    def addExpression(e)
      @param_list ||= []
      unless @name then
        @name = e
      else
        @param_list << e
      end
    end

    def to_vhdl
      if @expression then
        rest = "is %s" % vhdl(@expression)
      else
        rest = ""
      end
      tab("file    \t%-32s: %s %s %s" % [@name, @vhdlDefinedType && @vhdlDefinedType.name, @param_list.map{|e| vhdl(e)}.join(" "),rest])
    end

    def duplicate
      newobj = VhdlFileDeclaration.new(@name.dup)
      newobj.set_vhdlDefinedType(@vhdlDefinedType.duplicate) if @vhdlDefinedType
      @param_list.each{|para| newobj.add(para.dup)} if @param_list
      return newobj
    end
  end


  class VhdlSharedVariable < VerilogObject
    def to_s
      to_vhdl
    end

    def to_vhdl
      "shared "
    end

    def duplicate
      dup
    end
  end
end
