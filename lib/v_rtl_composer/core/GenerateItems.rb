# Copyright (c) 2017-2026 Junichiro Minamitani
# Supported by Verification Technology Inc.


## Control constructs allowed inside generate statements

module VRtlComposer
  module GenerateItems
    def addGenerateAssignment(e)
      addGenerateItem(e)
    end

    def addGenBeginBlock(e)
      addGenerateItem(e)
    end

    def addGenForStatement(e)
      addGenerateItem(e)
      addGenForLoopVariable(e)
    end

    def addGenIfStatement(e)
      addGenerateItem(e)
    end

    def addGenCaseStatement(e)
      addGenerateItem(e)
    end

    def addGenForLoopVariable(e)
      if loopRange = e.loopRange then
        addVariable(VhdlVariable.new(loopRange.varName, VhdlSubTypeSpecifier.new(VhdlTypeName.new("integer"))))
      end
    end
  end

  module ConnectGenerateItems

    def makeConnection(top_module)
      if @statementList then
        @statementList.each do |declaration|
          if declaration.is_a?(VariableDeclaration) then
            top_module.addVariable(declaration)
            if declaration.array then
              declaration.expandNameList(evalEnv).each do |netName| 
                net = Connection.new(declaration)
                net.add(netName) # Override net name
                top_module.add(net)
              end
            else
              top_module.add(Connection.new(declaration))
            end
          end
        end
        @statementList.each do |statement| 
          if statement.is_a?(AlwaysBlock) || statement.is_a?(InitialBlock) then
            statement.setParentAlwaysBlock
          end
          if statement.is_a?(GenerateAssignment) || statement.is_a?(GenIfStatement) || statement.is_a?(GenForStatement) || statement.is_a?(GenCaseStatement) || statement.is_a?(GenBeginBlock) ||
             statement.is_a?(Instance) || statement.is_a?(ContinuousAssignment) || statement.is_a?(AlwaysBlock) || statement.is_a?(VariableDeclaration) || statement.is_a?(InitialBlock) then
            statement.makeConnection(top_module)
          end
        end
      end
    end
  end

  module GetInstanceListInGenerateBlock

    def getInstanceList(statementList)
      inst_list = []

      collectInstanceList = lambda{|s|
        if s.is_a?(Instance) then
          inst_list.push(s)
        elsif s.is_a?(GenerateItems) then
          inst_list += s.getInstanceList
        elsif s.is_a?(GetInstanceListInGenerateBlock) then
          inst_list += s.getInstanceList
        end
      }

      if statementList.is_a?(Array) then
        statementList.each{|statement| collectInstanceList.call(statement)}
      elsif statementList.is_a?(GenerateItems)
        collectInstanceList.call(statementList)
      end
      inst_list
    end

  end


  ## genvar assignment

  class GenerateAssignment < VerilogObject
    include VariableAccess

    def addVerilogToken(e)
    end

    def addLhsExpression(e)
      @lhs = e
    end

    def lhs
      @lhs
    end

    def addExpression(e)
      @expression = e
    end

    def expression
      @expression
    end

    def to_s
      tab("#{@lhs} = #{@expression};")
    end

    def expand(env)
      eval(env)
      return []
    end

    def eval(env)
      # Since genvar is always expanded, record its value in the VerilogModule environment
      if vmod = getParentVerilogModule then
        setGenvarValue(env, @lhs.name, @expression.eval(env))
      else
        raise VerilogImplementationError.new("parent VerilogModule is not found: #{to_s}")
      end
    end

    def makeConnection(top_module)
      @lhs.makeConnection(top_module) if @lhs
      @expression.makeConnection(top_module) if @expression
    end

    def getInstanceList
      []
    end

    def duplicate
      newobj = GenerateAssignment.new
      newobj.add(@lhs.duplicate) if @lhs
      newobj.add(@expression.duplicate) if @expression
      return newobj
    end
  end



  ## if statement (generate block)

  class GenIfStatement < VerilogObject
    include IfStatement
    include VerilogBodyItems
    include GenerateItems

    def addGenerateItem(e)
      addThenStatement(e)
    end

    def addStatement(e)
      addThenStatement(e)
    end

    def addGenElseStatement(e)
      addElseStatement(e)
    end

    def expand(env)
      if @condExpression.eval(env) != 0 then
        return @thenStatement.expand(env)
      elsif @elseStatement
        return @elseStatement.expand(env)
      else
        return []
      end
    end

    include GetInstanceListInGenerateBlock

    def getInstanceList
      super([@thenStatement, @elseStatement])
    end

    def to_vhdl
      text = []
      text.push(tab("#{@name}: if #{vhdl(@condExpression)} generate") )
      text += vhdlStatementToStringArray(@thenStatement)

      if @elsIfStatementList then
        @elsIfStatementList.each do |statement|
          text += vhdlStatementToStringArray(statement)
        end
      end

      if @elseStatement then
        text.push(tab("else"))
        text += vhdlStatementToStringArray(@elseStatement)
      end
      text.push(tab("end generate #{@name};"))
      return text
    end

  end

  ## if-else statement (generate block)

  class GenElseStatement < VerilogObject
    include ElseStatement
    include VerilogBodyItems
    include GenerateItems

    def addGenerateItem(e)
      addStatement(e)
    end

    def expand(env)
      result = []
      if @statementList then
        @statementList.each {|s| result += s.expand(env)}
      end
      return result
    end

    include GetInstanceListInGenerateBlock

    def getInstanceList
      super(@statementList)
    end

  end


  ## for statement (generate block)

  class GenForStatement < VerilogObject
    include ForStatement
    include VerilogBodyItems
    include GenerateItems
    include VariableAccess

    @@gen_for_num = 0

    def addGenForInitStatement(e)
      addForInitStatement(e)
    end

    def addGenForCondExpression(e)
      addForCondExpression(e)
    end

    def addGenForUpdateStatement(e)
      addForUpdateStatement(e)
    end

    def addGenForLoopRange(e)
      addForLoopRange(e)
    end

    def addGenerateItem(e)
      addStatement(e)
    end

    def expand(env)
      if @loopRange then
        # VHDL style
        expand_vhdl(env)
      else
        # Verilog style
        expand_verilog(env)
      end
    end

    def expand_verilog(env)
      result = []
      @initAssignment.eval(env) if @initAssignment

      if @statementList then
        @statementList.each do |statement|
          if statement.is_a?(BeginBlock) then
            unless statement.name then
              @@gen_for_num += 1
              statement.setName("gen_for_%03d" % @@gen_for_num)
            end
          end
        end
      end

      while @condExpression.eval(env) != 0 do
        if @statementList then
          @statementList.each do |statement| 
            if statement.is_a?(BeginBlock) && statement.name then
              blockName = statement.name
            end

            genItemList = statement.expand(env)
            genItemList.each do |genItem|
              if genItem.is_a?(Instance) then
                (found_env, value) = getVariableValue(env, @initAssignment.varName)
                genItem.setName("#{blockName}_#{value}_#{genItem.name}")
              end
              result.push(genItem)
            end
          end
        end
        @updateAssignment.eval(env) if @updateAssignment
      end

      return result
    end

    def expand_vhdl(env)
      result = []

      loop_varName = @loopRange.varName
      (start, stop, step) = @loopRange.loop_values(env)
      loop_count = start

      if @statementList then
        @statementList.each do |statement|
          if statement.is_a?(BeginBlock) then
            unless statement.name then
              @@gen_for_num += 1
              statement.setName("gen_for_%03d" % @@gen_for_num)
            end
          end
        end
      end

      while loop_count <= stop do
        env.setGenvarValue(loop_varName, loop_count)

        if @statementList then
          @statementList.each do |statement| 
            if statement.is_a?(BeginBlock) && statement.name then
              blockName = statement.name
            end

            genItemList = statement.expand(env)
            genItemList.each do |genItem|
              if genItem.is_a?(Instance) then
                genItem.setName("#{blockName}_#{loop_count}_#{genItem.name}")
              end
              result.push(genItem)
            end
          end
        end
        loop_count += step
      end

      return result
    end

    def makeConnection(topmodule)
      if @loopRange then
        # VHDL style
        @loopRange.makeConnection(topmodule)
      else
        # Verilog style
        @initAssignment.makeConnection(topmodule) if @initAssignment
        @condExpression.makeConnection(topmodule) if @condExpression
        @updateAssignment.makeConnection(topmodule)  if @updateAssignment
      end

      if @statementList then
        @statementList.each do |statement| 
          statement.makeConnection(topmodule)
          if statement.is_a?(BeginBlock) then
            @@gen_for_num += 1
            statement.setName("g%d" % @@gen_for_num)
          end
        end
      end
    end

    include GetInstanceListInGenerateBlock

    def getInstanceList
      super(@statementList)
    end

    def to_vhdl
      text = []
      text.push(tab("#{@name}: for #{vhdl(@loopRange)} generate"))
      text += vhdlStatementToStringArray(@statementList)
      text.push(tab("end generate #{@name};"))
      return text
    end
  end


  ## for statement loop variable initialization (generate block)

  class GenForInitStatement < VerilogObject
    include ForInitStatement

    def addGenerateAssignment(e)
      addAssignment(e)
    end

  end

  ## for statement loop condition (generate block)

  class GenForCondExpression < VerilogObject
    include ForCondExpression
  end

  ## for statement loop variable update (generate block)

  class GenForUpdateStatement < VerilogObject
    include ForUpdateStatement

    def addGenerateAssignment(e)
      addAssignment(e)
    end

  end

  ## VHDL for-loop range

  class GenForLoopRange < VerilogObject
    include ForLoopRange
  end

  ## case statement (generate block)

  class GenCaseStatement < VerilogObject
    include CaseStatement

    def addGenCaseLabelStatement(e)
      addCaseLabelStatement(e)
    end

    def addGenCaseDefaultStatement(e)
      addCaseDefaultStatement(e)
    end

    def expand(env)
      value = @expression.eval(env)
      @caseList.each do |caseBranch|
        if caseBranch.is_a?(GenCaseLabelStatement) then
          caseBranch.condExpressionList.each do |expression|
            if expression.eval(env) == value  then
              return caseBranch.expand(env)
            end
          end
        elsif caseBranch.is_a?(GenCaseDefaultStatement) then
          return caseBranch.expand(env)
        else
          raise VerilogImplementationError.new("internal error, case label type error in generate loop")
        end
      end
      return []
    end

    include GetInstanceListInGenerateBlock

    def getInstanceList
      super(@caseList)
    end

  end

  ## case branch (generate block)

  class GenCaseLabelStatement < VerilogObject
    include CaseLabelStatement
    include VerilogBodyItems
    include GenerateItems

    def addGenerateItem(e)
      addStatement(e)
    end

    def expand(env)
      result = []
      if @statementList then
        @statementList.each {|s| result += s.expand(env)}
      end
      return result
    end

    include GetInstanceListInGenerateBlock

    def getInstanceList
      super(@statementList)
    end
  end

  ## case default branch (generate block)

  class GenCaseDefaultStatement < VerilogObject
    include CaseDefaultStatement
    include VerilogBodyItems
    include GenerateItems

    def addGenerateItem(e)
      addStatement(e)
    end

    def expand(env)
      result = []
      if @statementList then
        @statementList.each {|s| result += s.expand(env)}
      end
      return result
    end

    include GetInstanceListInGenerateBlock

    def getInstanceList
      super(@statementList)
    end
  end

  ## begin .. end block (generate block)

  class GenBeginBlock < VerilogObject
    include BeginBlock
    include VerilogBodyItems
    include GenerateItems
    include ConnectGenerateItems

    def addGenerateItem(e)
      addStatement(e)
    end

    def expand(env)
      result = []
      env = evalEnv || env # Prefer own environment
      if @statementList then
        @statementList.each {|s| result += s.expand(env)}
      end
      return result
    end

    def makeConnection(top_module)
      super
      if @name then
        @name = nil
      end
    end

    include GetInstanceListInGenerateBlock

    def getInstanceList
      super(@statementList)
    end

  end
end
