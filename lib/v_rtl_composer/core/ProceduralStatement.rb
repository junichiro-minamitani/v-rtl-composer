# Copyright (c) 2017-2026 Junichiro Minamitani
# Supported by Verification Technology Inc.


# Statements allowed inside an always block

module VRtlComposer
  module ProceduralStatement

    def addStatement(e)
      @statementList ||= []
      @statementList.push(e)
      e.setParent(self)
    end

    def addProceduralStatement(e)
      addStatement(e)
    end

    def addProceduralAssignment(e)
      addProceduralStatement(e)
    end

    def addProcIfStatement(e)
      addProceduralStatement(e)
    end

    def addProcForStatement(e)
      addProceduralStatement(e)
      addProcForLoopVariable(e)
    end

    def addProcCaseStatement(e)
      addProceduralStatement(e)
    end

    def addProcWhileStatement(e)
      addProceduralStatement(e)
    end

    def addProcBeginBlock(e)
      addProceduralStatement(e)
    end

    def addTaskCall(e)
      addProceduralStatement(e)
    end

    def addProcReturnStatement(e)
      addProceduralStatement(e)
    end

    def addEmptyStatement(e)
      addProceduralStatement(e)
    end

    def addVhdlAssertStatement(e)
      addProceduralStatement(e)
    end

    def addVhdlReportStatement(e)
      addProceduralStatement(e)
    end

    def addVhdlFileDeclaration(e)
      addProceduralStatement(e)
    end

    def addVhdlNullStatement(e)
      addProceduralStatement(e)
    end

    def addVhdlNextStatement(e)
      addProceduralStatement(e)
    end

    def addVhdlExitStatement(e)
      addProceduralStatement(e)
    end

    def addVhdlWaitStatement(e)
      addProceduralStatement(e)
    end

    def addProcForLoopVariable(e)
      if loopRange = e.loopRange then
        #addVariable(VhdlVariable.new(loopRange.varName, VhdlSubTypeSpecifier.new(VhdlTypeName.new("integer")))) 
      end
    end

  end


  # Procedural assignment statement

  class ProceduralAssignment < VerilogObject
    include VariableAccess

    def addVerilogToken(e)
      addSymbol(e.value)
    end

    def addSymbol(e)
      @op = e
    end

    def addLhsExpression(e)
      @lhs = e
    end

    def addExpression(e)
      @expression = e
    end

    def addVhdlAssignmentDelay(e)
      @delay = e
    end


    def lhs
      @lhs
    end

    def expression
      @expression
    end

    def to_s
      tab("#{@lhs} #{@op} #{@expression};")
    end

    def to_vhdl
      tab("#{vhdl(@lhs)} #{@op} #{vhdl(@expression)}#{vhdl(@delay)};")
    end

    def expand(env)
      newobj = ProceduralAssignment.new
      newobj.add(@op) if @op
      newobj.add(@lhs.expand(env)) if @lhs
      newobj.add(@expression.expand(env)) if @expression
      newobj.add(@delay) if @delay
      return [newobj]
    end

    def duplicate
      newobj = ProceduralAssignment.new
      newobj.add(@op) if @op
      newobj.add(@lhs.duplicate) if @lhs
      newobj.add(@expression.duplicate) if @expression
      newobj.add(@delay.duplicate) if @delay
      return newobj
    end

    def makeConnection(topmodule)
      if @lhs then
        if @parentAlwaysBlock.is_a?(AlwaysBlock) then
          @lhs.setProceduralAssignment
        elsif @parentAlwaysBlock.is_a?(InitialBlock) then
          @lhs.setInitialValueAssignment
        end
        @lhs.makeConnection(topmodule) 
      end
      @expression.makeConnection(topmodule) if @expression
    end

    def eval(env)
      setVariableValue(env, @lhs.name, @expression.eval(env))
    end

    def propergateGroup(group)
      @lhs.propergateGroup(group) if @lhs
      @expression.propergateGroup(group) if @expression
    end

    def setParentAlwaysBlock(e)
      @parentAlwaysBlock = e
      @lhs.setParentAlwaysBlock(e) if @lhs
    end

  end


  # if statement

  class ProcIfStatement < VerilogObject
    include IfStatement
    include ProceduralVariableDeclaration
    include ProceduralStatement

    def addProceduralStatement(e)
      addThenStatement(e)
    end

    def addProcElsIfStatement(e)
      addElsIfStatement(e)
    end

    def addProcElseStatement(e)
      addElseStatement(e)
    end

    def expand(env)
      newobj = ProcIfStatement.new
      if @condExpression.clock_event_exist then
        newobj.add(@condExpression.duplicate) if @condExpression
      else
        newobj.add(@condExpression.expand(env)) if @condExpression
      end
      newobj.add(@thenStatement.expand(env)) if @thenStatement
      @elsIfStatementList.each{|eif| newobj.add(eif.expand(env))} if @elsIfStatementList
      newobj.add(@elseStatement.expand(env)) if @elseStatement
      return newobj
    end
  end

  class ProcElsIfStatement < VerilogObject
    include ElsIfStatement
    include ProceduralVariableDeclaration
    include ProceduralStatement

    def addProceduralStatement(e)
      addThenStatement(e)
    end

    def expand(env)
      newobj = ProcElsIfStatement.new
      if @condExpression.clock_event_exist then
        newobj.add(@condExpression.duplicate) if @condExpression
      else
        newobj.add(@condExpression.expand(env)) if @condExpression
      end
      newobj.add(@thenStatement.expand(env)) if @thenStatement
      return newobj
    end
  end

  class ProcElseStatement < VerilogObject
    include ElseStatement
    include ProceduralVariableDeclaration
    include ProceduralStatement

    def addProceduralStatement(e)
      addStatement(e)
    end

    def expand(env)
      newobj = ProcElseStatement.new
      if @statementList then
        @statementList.each {|st| newobj.add(st.expand(env))}
      end
      return newobj
    end
  end


  # for statement

  class ProcForStatement < VerilogObject
    include ForStatement
    include ProceduralVariableDeclaration
    include ProceduralStatement

    def addProcForInitStatement(e)
      addForInitStatement(e)
    end

    def addProcForCondExpression(e)
      addForCondExpression(e)
    end

    def addProcForUpdateStatement(e)
      addForUpdateStatement(e)
    end

    def addProcForLoopRange(e)
      addForLoopRange(e)
    end

    def addProceduralStatement(e)
      addStatement(e)
    end

    def expand(env)
      newobj = ProcForStatement.new
      if @loopRange then
        # VHDL style
        newobj.add(@loopRange.expand(env))
      else
        # Verilog style
        newobj.add(@initAssignment.expand(env)) if @initAssignment
        newobj.add(@condExpression.expand(env)) if @condExpression
        newobj.add(@updateAssignment.expand(env)) if @updateAssignment
      end
      if @statementList then
        @statementList.each {|statement| newobj.add(statement.expand(env))}
      end
      return newobj
    end
  end


  class ProcForInitStatement < VerilogObject
    include ForInitStatement

    def addProceduralAssignment(e)
      addAssignment(e)
    end

    def expand(env)
      newobj = ProcForInitStatement.new
      newobj.add(@initialize.expand(env)) if @initialize
      return newobj
    end
  end

  class ProcForCondExpression < VerilogObject
    include ForCondExpression

    def expand(env)
      newobj = ProcForCondExpression.new
      newobj.add(@expression.expand(env)) if @expression
      return newobj
    end
  end

  class ProcForUpdateStatement < VerilogObject
    include ForUpdateStatement

    def addProceduralAssignment(e)
      addAssignment(e)
    end

    def expand(env)
      newobj = ProcForUpdateStatement.new
      newobj.add(@update.expand(env)) if @update
      return newobj
    end
  end

  class ProcForLoopRange < VerilogObject
    include ForLoopRange

    def expand(env)
      newobj = ProcForLoopRange.new(@loop_variable, @direction)
      @range_expression.each {|e| newobj.add(e.expand(env))}
      return newobj
    end
  end

  # case statement

  class ProcCaseStatement < VerilogObject
    include CaseStatement
    include ProceduralStatement


    def addProcCaseLabelStatement(e)
      addCaseLabelStatement(e)
    end

    def addProcCaseDefaultStatement(e)
      addCaseDefaultStatement(e)
    end

    def expand(env)
      newobj = ProcCaseStatement.new(@type)
      newobj.add(@expression) if @expression
      if @caseList then
        @caseList.each {|caseBranch| newobj.add(caseBranch.expand(env))}
      end
      return newobj
    end
  end

  class ProcCaseLabelStatement < VerilogObject
    include CaseLabelStatement
    include ProceduralVariableDeclaration
    include ProceduralStatement

    def addProceduralStatement(e)
      addStatement(e)
    end

    def expand(env)
      newobj = ProcCaseLabelStatement.new
      if @condExpressionList then
        @condExpressionList.each {|expr| newobj.add(expr.expand(env))}
      end
      if @statementList then
        @statementList.each {|st| newobj.add(st.expand(env))}
      end
      return newobj
    end
  end

  class ProcCaseDefaultStatement < VerilogObject
    include CaseDefaultStatement
    include ProceduralVariableDeclaration
    include ProceduralStatement

    def addProceduralStatement(e)
      addStatement(e)
    end

    def expand(env)
      newobj = ProcCaseDefaultStatement.new
      if @statementList then
        @statementList.each {|st| newobj.add(st.expand(env))}
      end
      return newobj
    end
  end

  class ProcWhileStatement < VerilogObject
    include WhileStatement
    include ProceduralVariableDeclaration
    include ProceduralStatement

    def addProceduralStatement(e)
      addStatement(e)
    end

    def expand(env)
      newobj = ProcWhileStatement.new
      newobj.add(@condExpression.expand(env)) if @condExpression
      if @statementList then
        @statementList.each {|statement| newobj.add(statement.expand(env))}
      end
      return newobj
    end
  end


  # begin .. end block

  class ProcBeginBlock < VerilogObject
    include BeginBlock
    include ProceduralVariableDeclaration
    include ProceduralStatement

    def addProceduralStatement(e)
      addStatement(e)
    end

    def expand(env)
      env = evalEnv || env # Prefer own environment
      newobj = ProcBeginBlock.new
      newobj.addString(@name) if @name
      if @statementList then
        @statementList.each {|st| newobj.add(st.expand(env))}
      end
      return newobj
    end
  end


  # task call

  class TaskCall < VerilogObject

    def addExpression(e)
      @argumentList ||= []
      @argumentList.push(e)
    end

    def addVhdlArgumentMap(e)
      addExpression(e)
    end

    def to_s
      tab("#{@name}(#{@argumentList.join(',')});")
    end

    def to_vhdl
      tab("#{@name}(#{@argumentList.map{|e| vhdl(e)}.join(',')});")
    end


    def expand(env)
      newobj = TaskCall.new
      newobj.addString(@name) if @name
      if @argumentList then
        @argumentList.each {|arg| newobj.add(arg.expand(env))}
      end
      return newobj
    end

    def duplicate
      newobj = TaskCall.new
      newobj.addString(@name.dup) if @name
      @argumentList.each {|arg| newobj.add(arg.duplicate)} if @argumentList
      return newobj
    end


    def makeConnection(topmodule)
      if @argumentList then
        @argumentList.each {|arg| arg.makeConnection(topmodule)}
      end
    end

    def propergateGroup(group)
      if @argumentList then
        @argumentList.each {|arg| arg.propergateGroup(group)}
      end
    end

    def setParentAlwaysBlock(e)
      # TODO: Support inside task calls?
    end
  end


  # return statement

  class ProcReturnStatement < VerilogObject
    include ReturnStatement

    def expand(env)
      newobj = ProcReturnStatement.new
      newobj.add(@expression.expand(env)) if @expression
      return [newobj]
    end

    def makeConnection(topmodule)
      @expression.makeConnection(topmodule) if @expression
    end

    def propergateGroup(group)
      @expression.propergateGroup(group) if @expression
    end

    def setParentAlwaysBlock(e)
    end
  end



  # Empty statement

  class EmptyStatement < VerilogObject
    def to_s
      tab(";")
    end

    def expand(env)
      return EmptyStatement.new
    end

    def makeConnection(topmodule)
    end

    def propergateGroup(group)
    end

    def setParentAlwaysBlock(e)
    end

    def duplicate
      return dup
    end
  end

  class VhdlNullStatement < VerilogObject
    include NullStatement

    def expand(env)
      return VhdlNullStatement.new
    end

    def makeConnection(topmodule)
    end

    def propergateGroup(group)
    end

    def setParentAlwaysBlock(e)
    end
  end

  class VhdlExitStatement < VerilogObject
    include ExitStatement

    def expand(env)
      return VhdlExitStatement.new
    end

    def makeConnection(topmodule)
    end

    def propergateGroup(group)
    end

    def setParentAlwaysBlock(e)
    end
  end

  class VhdlNextStatement < VerilogObject
    include NextStatement

    def expand(env)
      return VhdlNextStatement.new
    end

    def makeConnection(topmodule)
    end

    def propergateGroup(group)
    end

    def setParentAlwaysBlock(e)
    end
  end

  class VhdlWaitStatement < VerilogObject
    include WaitStatement

    def expand(env)
      return VhdlWaitStatement.new
    end

    def makeConnection(topmodule)
    end

    def propergateGroup(group)
    end

    def setParentAlwaysBlock(e)
    end
  end
end
