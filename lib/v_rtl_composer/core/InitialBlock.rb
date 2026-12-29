# Copyright (c) 2017-2026 Junichiro Minamitani
# Supported by Verification Technology Inc.

module VRtlComposer
  class InitialBlock < VerilogObject
    include ProceduralStatement
    include Groupable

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
      text.push(tab("initial"))
      incIndentLevel
      text.push(@statement.to_s)
      decIndentLevel
      return text
    end

    def to_vhdl
      text = []
      text.push(tab("process begin"))
      incIndentLevel
      text.push(vhdl(@statement))
      text.push(tab("wait;"))
      decIndentLevel
      text.push(tab("end process;"))
      return text
    end

    def expand(env)
      newobj = InitialBlock.new
      newobj.add(@statement.expand(env)) if @statement
      return [newobj]
    end

    def makeConnection(topmodule)
      @statement.makeConnection(topmodule) if @statement
    end

    def propergateGroup(group)
      @statement.propergateGroup(group) if @statement
    end

    def setParentAlwaysBlock
      @statement.setParentAlwaysBlock(self) if @statement
    end

    def duplicate
      newobj = InitialBlock.new
      newobj.add(@statement.duplicate) if @statement
      return newobj
    end
  end
end
