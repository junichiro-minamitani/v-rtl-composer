# Copyright (c) 2017-2026 Junichiro Minamitani
# Supported by Verification Technology Inc.

module VRtlComposer
  class GenerateBlock < VerilogObject
    include VerilogBodyItems
    include GenerateItems
    include ConnectGenerateItems
    include GetInstanceListInGenerateBlock

    def addGenerateItem(e)
      addStatement(e)
    end

    def to_s
      text = []
      text.push(tab("generate"))
      incIndentLevel
      text += verilogStatementToStringArray(@statementList)
      decIndentLevel
      text.push(tab("endgenerate"))
      return text
    end

    def to_vhdl
      return vhdlStatementToStringArray(@statementList)
    end

    def link
      if @statementList then
        @statementList.each do |statement|
          if statement.is_a?(Parameter) then
            setConstantValue(statement.name, statement.expression.eval(evalEnv))
          end
    #     if statement.is_a?(Instance) then
    #       statement.link
    #     end
        end
      end
    end

    def expand
      result = []
      if @statementList then
        @statementList.each do |statement| 
          v = statement.expand(evalEnv)
          if v.is_a?(Array) then
            result += v
          else
            result.push(v)
          end
        end
      end
      return result
    end

    def getInstanceList
      super(@statementList)
    end

    def duplicate
      newobj = GenerateBlock.new
      @statementList.each{|statement| newobj.add(statement.duplicate)} if @statementList
      return newobj
    end

  end
end
