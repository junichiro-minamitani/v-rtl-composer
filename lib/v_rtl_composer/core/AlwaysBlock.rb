# Copyright (c) 2017-2026 Junichiro Minamitani
# Supported by Verification Technology Inc.

module VRtlComposer
  class AlwaysBlock < VerilogObject
    include ProceduralVariableDeclaration
    include ProceduralStatement
    include Groupable

    def addSensitivityList(e)
      @sensitivityList = e
    end

    # Items added via ProceduralVariableDeclaration go into
    # @statementList.
    # Override method in ProceduralStatement

    def addProceduralStatement(e)
      @statement = e
      e.setParent(self)

      if @statement.is_a?(BeginBlock) && @statement.name then
        add(@statement.name)
      end
    end

    def statement
      @statement
    end

    def to_s
      text = []
      text.push(tab("always @#{@sensitivityList}"))
      incIndentLevel
      text.push(@statement.to_s)
      decIndentLevel
      return text
    end

    def to_vhdl
      text = []
      label = ""
      label = "#{@name}: " if @name
      text.push(tab("#{label}process #{vhdl(@sensitivityList)}"))
      incIndentLevel
      if @statementList then
        @statementList.each do |e|
          text += vhdlStatementToStringArray(e)
        end
      end
      decIndentLevel
      text.push(tab("begin"))
      incIndentLevel
      text.push(vhdl(@statement))
      decIndentLevel
      text.push(tab("end process #{@name};"))
      return text
    end

    def expand(env)
      newobj = AlwaysBlock.new
      newobj.add(@sensitivityList) if @sensitivityList
      newobj.add(@statement.expand(env)) if @statement
      return [newobj]
    end

    def makeConnection(topmodule)
      @sensitivityList.makeConnection(topmodule) if @sensitivityList
      @statement.makeConnection(topmodule) if @statement
    end

    def propergateGroup(group)
      @sensitivityList.propergateGroup(group) if @sensitivityList
      @statement.propergateGroup(group) if @statement
    end

    def setParentAlwaysBlock
      @statement.setParentAlwaysBlock(self) if @statement
    end

    def duplicate
      newobj = AlwaysBlock.new
      newobj.add(@sensitivityList.duplicate) if @sensitivityList
      newobj.add(@statement.duplicate) if @statement
      return newobj
    end
  end


  class SensitivityList < VerilogObject
    def addSensitivityVariable(e)
      @variableList ||= []
      @variableList.push(e)
    end

    def addVerilogToken(e)
      if e.match?(:asterisk) then
        addSymbol(e.value)
      end
    end

    def addSymbol(e)
      if e == :asterisk then
        @asterisk = "*"
      end
    end

    def to_s
      "(#{@asterisk || @variableList && @variableList.join(' or ')})"
    end

    def to_vhdl
      "(#{@variableList && @variableList.dup.map!{|v| vhdl(v)}.join(',')})"
    end

    def makeConnection(topmodule)
      if @variableList then
        @variableList.each {|v| v.makeConnection(topmodule)}
      end
    end

    def propergateGroup(group)
      if @variableList then
        @variableList.each {|v| v.propergateGroup(group)}
      end
    end

    def duplicate
      newobj = SensitivityList.new
      newobj.add(:asterisk) if @asterisk
      @variableList.each {|var| newobj.add(var.duplicate)} if @variableList
      return newobj
    end
  end


  class SensitivityVariable < VerilogObject

    def addVerilogToken(e)
      addSymbol(e.value)
    end

    def addSymbol(e)
      if e == :posedge || e == :negedge then
        @edge = e
      end
    end

    def addExpression(e)
      @expression = e
    end

    def to_s
      "#{@edge} #{@expression}"
    end

    def to_vhdl
      "#{vhdl(@expression)}"
    end

    def bitWidth(env)
      @expression.bitWidth(env) if @expression
    end

    def validBitMask(env)
      @expression.validBitMask(env) if @expression
    end

    def makeConnection(topmodule)
      @expression.makeConnection(topmodule) if @expression
    end

    def propergateGroup(n)
      @expression.propergateGroup(n) if @expression
    end

    def duplicate
      newobj = SensitivityVariable.new
      newobj.add(@edge) if @edge
      newobj.add(@expression.duplicate) if @expression
      return newobj
    end
  end
end
