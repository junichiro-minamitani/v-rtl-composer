# Copyright (c) 2017-2026 Junichiro Minamitani
# Supported by Verification Technology Inc.

# Common control statements shared inside always and generate blocks

## Implementation of if statement

module VRtlComposer
  module IfStatement
    def addExpression(e)
      @condExpression = e
      e.setParent(self) if e
    end

    def addThenStatement(e)
      @thenStatement = e
      e.setParent(self) if e
    end

    def addElsIfStatement(e)
      @elsIfStatementList ||= []
      @elsIfStatementList.push(e)
      e.setParent(self) if e
    end

    def addElseStatement(e)
      @elseStatement = e
      e.setParent(self) if e
    end

    def eval(env)
      if @condExpression.eval(env) != 0 then
        @thenStatement.eval(env)
      else
        if @elsIfStatementList then
          @elsIfStatementList.each do |statement|
            if statement.condExpression.eval(env) != 0 then
              statement.eval(env)
              return nil
            end
          end
        end
        if @elseStatement then
          @elseStatement.eval(env)
        end
      end
      return nil
    end

    def makeConnection(topmodule)
      @condExpression.makeConnection(topmodule) if @condExpression
      @thenStatement.makeConnection(topmodule) if @thenStatement
      @elsIfStatementList.each{|eif| eif.makeConnection(topmodule)} if @elsIfStatementList
      @elseStatement.makeConnection(topmodule) if @elseStatement
    end

    def propergateGroup(group)
      @condExpression.propergateGroup(group) if @condExpression
      @thenStatement.propergateGroup(group) if @thenStatement
      @elsIfStatementList.each{|eif| eif.propergateGroup(group)} if @elsIfStatementList
      @elseStatement.propergateGroup(group) if @elseStatement
    end

    def setParentAlwaysBlock(e)
      @thenStatement.setParentAlwaysBlock(e) if @thenStatement
      @elsIfStatementList.each{|eif| eif.setParentAlwaysBlock(e)} if @elsIfStatementList
      @elseStatement.setParentAlwaysBlock(e) if @elseStatement
    end

    def to_s
      first_line =tab("if(#{@condExpression})") 
      text = []
      text += verilogStatementToStringArray(@thenStatement)
      if text.length > 0 then
        if @thenStatement.is_a?(ProceduralAssignment) || @thenStatement.is_a?(BeginBlock) || @thenStatement.is_a?(GenerateAssignment)  || @thenStatement.is_a?(ContinuousAssignment) then
          text[0] = first_line + text[0].gsub(/\s+/," ")
        else
          text.unshift(first_line)
        end
      else
        text.push(first_line)
      end

      if @elseStatement then
        first_line = tab("else")
        current_line = text.length
        text += verilogStatementToStringArray(@elseStatement)
        text[current_line] = first_line + text[current_line].gsub(/\s+/," ") if text.length > current_line
      end
      return text
    end

    def to_vhdl
      text = []
      text.push(tab("if #{vhdl(@condExpression)} then") )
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
      text.push(tab("end if;"))
      return text
    end


    def duplicate
      newobj = self.class.new
      newobj.add(@name) if @name
      newobj.add(@condExpression.duplicate) if @condExpression
      newobj.add(@thenStatement.duplicate) if @thenStatement
      @elsIfStatementList.each{|eif| newobj.add(eif.duplicate)} if @elsIfStatementList
      newobj.add(@elseStatement.duplicate) if @elseStatement
      return newobj
    end
  end

  ## Implementation of if statement (elsif)

  module ElsIfStatement
    def addExpression(e)
      @condExpression = e
      e.setParent(self) if e
    end

    def addThenStatement(e)
      @thenStatement = e
      e.setParent(self) if e
    end

    def condExpression
      @condExpression
    end

    def eval(env)
      if @condExpression.eval(env) != 0 then
        @thenStatement.eval(env)
      end
      return nil
    end

    def makeConnection(topmodule)
      @condExpression.makeConnection(topmodule) if @condExpression
      @thenStatement.makeConnection(topmodule) if @thenStatement
    end

    def propergateGroup(group)
      @condExpression.propergateGroup(group) if @condExpression
      @thenStatement.propergateGroup(group) if @thenStatement
    end

    def setParentAlwaysBlock(e)
      @thenStatement.setParentAlwaysBlock(e) if @thenStatement
    end

    def to_vhdl
      text = []
      text.push(tab("elsif #{vhdl(@condExpression)} then") )
      text += vhdlStatementToStringArray(@thenStatement)
      return text
    end

    def duplicate
      newobj = self.class.new
      newobj.add(@condExpression.duplicate) if @condExpression
      newobj.add(@thenStatement.duplicate) if @thenStatement
      return newobj
    end
  end

  ## Implementation of if statement (else)

  module ElseStatement
    def eval(env)
      if @statementList then
        @statementList.each {|s| s.eval(env)}
      end
      return nil
    end

    def makeConnection(topmodule)
      if @statementList then
        @statementList.each {|st| st.makeConnection(topmodule)}
      end
    end

    def propergateGroup(group)
      if @statementList then
        @statementList.each {|st| st.propergateGroup(group)}
      end
    end

    def setParentAlwaysBlock(e)
      if @statementList then
        @statementList.each {|st| st.setParentAlwaysBlock(e)}
      end
    end

    def to_s
      verilogStatementToStringArray(@statementList)
    end

    def to_vhdl
      vhdlStatementToStringArray(@statementList)
    end

    def duplicate
      newobj = self.class.new
      if @statementList then
        @statementList.each {|st| newobj.add(st.duplicate)}
      end
      return newobj
    end
  end


  ## Implementation of for statement

  module ForStatement
    def addForInitStatement(e)
      @initAssignment = e
      e.setParent(self) if e
    end

    def addForCondExpression(e)
      @condExpression = e
      e.setParent(self) if e
    end

    def addForUpdateStatement(e)
      @updateAssignment = e
      e.setParent(self) if e
    end

    def addForLoopRange(e)
      @loopRange = e
      e.setParent(self) if e
    end

    def loopRange
      @loopRange
    end

    def eval(env)
      if @loopRange then
        # VHDL style
        loop_varName = @loopRange.varName
        (start, stop, step) = @loopRange.loop_values(env)

        if start && stop && step then
          loop_count = start
          while loop_count <= stop do
            env.setConstantValue(loop_varName, loop_count)
            if @statementList then
              @statementList.each {|s| s.eval(env)}
            end
            loop_count += step
          end
        end
      else
        # Verilog style
        @initAssignment.eval(env) if @initAssignment

        while @condExpression.eval(env) != 0 do
          if @statementList then
            @statementList.each {|s| s.eval(env)}
          end
          @updateAssignment.eval(env) if @updateAssignment
        end
      end
      return nil
    end

  # def makeConnection(topmodule)
  #   @initAssignment.makeConnection(topmodule) if @initAssignment
  #   @condExpression.makeConnection(topmodule) if @condExpression
  #   @updateAssignment.makeConnection(topmodule) if @updateAssignment
  #   if @statementList then
  #     @statementList.each {|st| st.makeConnection(topmodule)}
  #   end
  # end

    def makeConnection(topmodule)
      if @loopRange then
        # VHDL style
        # Begin
        if Obfuscation.run then
          @loopRange.makeConnection(topmodule)
          # TODO: End of section added for Obfuscation. Note that check_design now reports errors for for-loop variables
          if @statementList then
            @statementList.each {|statement| statement.makeConnection(topmodule)}
          end
        end
        # TODO: End of section added for Obfuscation (to rename loop variables). Are there any other side effects?

        env = topmodule.evalEnv
        loop_varName = @loopRange.varName
        (start, stop, step) = @loopRange.loop_values(env)

        if start && stop && step then
          loop_count = start
          while loop_count <= stop do
            env.setConstantValue(loop_varName, loop_count)
            if @statementList then
              @statementList.each {|statement| statement.makeConnection(topmodule)}
            end
            loop_count += step
          end
        end
      else
        # Verilog style
        # Begin
        if Obfuscation.run then
          @initAssignment.makeConnection(topmodule) if @initAssignment
          @condExpression.makeConnection(topmodule) if @condExpression
          @updateAssignment.makeConnection(topmodule) if @updateAssignment
          # TODO: End of section added for Obfuscation. Note that check_design now reports errors for for-loop variables
          if @statementList then
            @statementList.each {|statement| statement.makeConnection(topmodule)}
          end
        end
        # TODO: End of section added for Obfuscation (to rename loop variables). Are there any other side effects?

        env = topmodule.evalEnv
        @initAssignment.eval(env) if @initAssignment

        if @condExpression then
          while @condExpression.eval(env) != 0 do
            if @statementList then
              @statementList.each {|statement| statement.makeConnection(topmodule)}
            end
            @updateAssignment.eval(env) if @updateAssignment
          end
        end
      end
    end


    def propergateGroup(group)
      if @loopRange then
        # VHDL style
        @loopRange.propergateGroup(group)
      else
        # Verilog style
        @initAssignment.propergateGroup(group) if @initAssignment
        @condExpression.propergateGroup(group) if @condExpression
        @updateAssignment.propergateGroup(group) if @updateAssignment
      end
      if @statementList then
        @statementList.each {|st| st.propergateGroup(group)}
      end
    end

    def setParentAlwaysBlock(e)
      if @loopRange then
        # VHDL style
        @loopRange.setParentAlwaysBlock(e)
      else
        # Verilog style
        @initAssignment.setParentAlwaysBlock(e) if @initAssignment
        @updateAssignment.setParentAlwaysBlock(e) if @updateAssignment
      end
      # Common
      if @statementList then
        @statementList.each {|st| st.setParentAlwaysBlock(e)}
      end
    end

    def to_s
      first_line = tab("for(#{@initAssignment} #{@condExpression};#{@updateAssignment}".sub(/;$/,")").gsub(/\s+/," "))
      text = []
      text += verilogStatementToStringArray(@statementList)
      if text.length > 0 then
        text[0] = first_line + text[0].gsub(/\s+/," ") 
      else
        text.push(first_line + @statementList.to_s)
      end
      return text
    end

    def to_vhdl
      text = []
      text.push(tab("for #{vhdl(@loopRange)} loop"))
      text += vhdlStatementToStringArray(@statementList)
      text.push(tab("end loop;"))
      return text
    end

    def duplicate
      newobj = self.class.new
      newobj.add(@name) if @name
      newobj.add(@initAssignment.duplicate) if @initAssignment
      newobj.add(@condExpression.duplicate) if @condExpression
      newobj.add(@updateAssignment.duplicate) if @updateAssignment
      newobj.add(@loopRange.duplicate) if @loopRange
      @statementList.each {|st| newobj.add(st.duplicate)} if @statementList
      return newobj
    end
  end


  ## Implementation of for statement (loop variable initialization)

  module ForInitStatement
    def addSymbol(e)
      @varType = e
    end

    def addAssignment(e)
      @initialize = e
      e.setParent(self) if e
    end

    def eval(env)
      if @varType then
        if @varType == :integer || @varType == :int then
          env.addVariable(IntegerDeclaration.new(varName));
        end
      end
      if @initialize then
        @initialize.eval(env) 
      end
    end

    def makeConnection(topmodule)
      @initialize.makeConnection(topmodule) if @initialize
    end

    def propergateGroup(group)
      @initialize.propergateGroup(group) if @initialize
    end

    def setParentAlwaysBlock(e)
      @initialize.setParentAlwaysBlock(e) if @initialize
    end

    def to_s
      "#{@varType ? "#{@varType} " : ""}#{@initialize.to_s}"
    end

    def varName
      @initialize.lhs.name
    end

    def initialValue
      @initialize.expression
    end

    def duplicate
      newobj = self.class.new
      newobj.add(@varType) if @varType
      newobj.add(@initialize.duplicate) if @initialize
      return newobj
    end
  end

  ## Implementation of for statement (loop condition)

  module ForCondExpression
    def addExpression(e)
      @expression = e
      e.setParent(self) if e
    end

    def eval(env)
      @expression.eval(env) if @expression
    end

    def makeConnection(topmodule)
      @expression.makeConnection(topmodule) if @expression
    end

    def propergateGroup(group)
      @expression.propergateGroup(group) if @expression
    end

    def to_s
      @expression.to_s
    end

    def finalValue
      @expression.rightExpression
    end

    def duplicate
      newobj = self.class.new
      newobj.add(@expression.duplicate) if @expression
      return newobj
    end
  end

  ## Implementation of for statement (loop variable update)

  module ForUpdateStatement
    def addAssignment(e)
      @update = e
      e.setParent(self) if e
    end

    def eval(env)
      @update.eval(env) if @update
    end

    def makeConnection(topmodule)
      @update.makeConnection(topmodule) if @update
    end

    def propergateGroup(group)
      @update.propergateGroup(group) if @update
    end

    def setParentAlwaysBlock(e)
      @update.setParentAlwaysBlock(e) if @update
    end

    def to_s
      @update.to_s
    end

    def duplicate
      newobj = self.class.new
      newobj.add(@update.duplicate) if @update
      return newobj
    end
  end

  ## Implementation of VHDL for-loop range

  module ForLoopRange
    def addString(e)
      @loop_variable = e
    end

    def varName
      @loop_variable
    end

    def addSymbol(e)
      @direction = e
    end

    def direction
      @direction
    end

    def addExpression(e)
      @range_expression ||= []
      @range_expression.push(e)
    end


    def left_val(env)
      @range_expression[0].eval(env).left(env)
    end

    def right_val(env)
      @range_expression[0].eval(env).right(env)
    end

    def loop_values(env)
      if @range_expression.length == 2 then
        left  = @range_expression[0].eval(env)
        right = @range_expression[1].eval(env)
        if @direction == :to && left <= right then
          return left, right, 1
        elsif @direction == :downto && left >= right then
          return right, left, 1
        else
          return nil, nil, nil
        end
      else
        range = @range_expression[0].eval(env)
        left  = range.leftSide(env).eval(env)
        right = range.rightSide(env).eval(env)
        if left <= right then
          return left, right, 1
        else
          return right, left, 1
        end
      end
    end

    def to_vhdl
      if @range_expression.length == 2 then
        "#{varName} in #{vhdl(@range_expression[0])} #{@direction} #{vhdl(@range_expression[1])}" 
      else
        "#{varName} in #{vhdl(@range_expression[0])}" 
      end
    end

    def makeConnection(topmodule)
      # Because the loop variable name is a String (not a VariableReference), makeConnection cannot be called on it.
      # Connection checks may report errors where the loop variable is referenced.
      # This only affects Obfuscation, and VHDL obfuscation is not planned, so leave it as is.
      if @range_expression then
        @range_expression.each{|e| e.makeConnection(topmodule)}
      end
    end

    def propergateGroup(group)
      if @range_expression then
        @range_expression.each{|e| e.propergateGroup(group)}
      end
    end

    def setParentAlwaysBlock(e)
  #   Not needed because the loop range expression is read-only
  #   if @range_expression then
  #     @range_expression.each{|e| e.setParentAlwaysBlock(e)}
  #   end
    end

    def duplicate
      newobj = self.class.new
      newobj.add(@loop_variable) if @loop_variable
      newobj.add(@direction) if @direction
      @range_expression.each{|expr| newobj.add(expr.duplicate)} if @range_expression
      return newobj
    end
  end


  ## Implementation of case statement

  module CaseStatement

    def addVerilogToken(e)
      addSymbol(e.value)
    end

    def addSymbol(e)
      @type = e
    end

    def addExpression(e)
      @expression = e
      e.setParent(self) if e
    end

    def addCaseLabelStatement(e)
      @caseList ||= []
      @caseList.push(e)
      e.setParent(self) if e
    end

    def addCaseDefaultStatement(e)
      @caseList ||= []
      @caseList.push(e)
      e.setParent(self) if e
    end

    def eval(env)
      value = @expression.eval(env)
      @caseList.each do |caseBranch|
        if caseBranch.is_a?(CaseLabelStatement) then
          caseBranch.condExpressionList.each do |expression|
            compare_value = expression.eval(env)
            if compare_value.is_?(Integer) then
              if compare_value == value  then
                caseBranch.statement.eval(env)
                return 
              end
            elsif compare_value.is_a?(VhdlRangeDefiniton) then
              if compare_value.range(env).include?(val) then
                caseBranch.statement.eval(env)
                return 
              end
            else
              raise VerilogImplementationError.new("#{self.class}:#{__method__}: unsupported #{to_vhdl}")
            end
          end
        elsif caseBranch.is_a?(CaseDefaultStatement) then
          caseBranch.statement.eval(env)
          return 
        else
          raise VerilogImplementationError.new("internal error, case label type error")
        end
      end
      return nil
    end

    def makeConnection(topmodule)
      @expression.makeConnection(topmodule) if @expression
      if @caseList then
        @caseList.each {|caseBranch| caseBranch.makeConnection(topmodule)}
      end
    end

    def propergaeteGroup(group)
      @expression.propergaeteGroup(group) if @expression
      if @caseList then
        @caseList.each {|caseBranch| caseBranch.propergaeteGroup(group)}
      end
    end

    def setParentAlwaysBlock(e)
      if @caseList then
        @caseList.each {|caseBranch| caseBranch.setParentAlwaysBlock(e)}
      end
    end

    def addAttribute(e)
      @attribute_list ||= []
      @attribute_list.push(e)
    end

    def to_s
      text = []
      if @attribute_list then
        text.push(tab("#{@attribute_list.map{|a| a.to_s}.join}"))
      end
      text.push(tab("#{@type}(#{@expression})"))
      if @caseList then
        maxLength = 0
        @caseList.each do |caseBranch|
          labelLength = caseBranch.labelText.length
          if labelLength > maxLength then
            maxLength = labelLength
          end
        end

        @caseList.each do |caseBranch| 
          text += caseBranch.to_s(maxLength)
        end
      end
      text.push(tab("endcase"))
      return text
    end

    def to_vhdl
      text = []
      text.push(tab("case #{vhdl(@expression)} is"))
      incIndentLevel
      if @caseList then
        maxLength = 0
        @caseList.each do |caseBranch|
          labelLength = caseBranch.labelText.length
          if labelLength > maxLength then
            maxLength = labelLength
          end
        end

        @caseList.each do |caseBranch| 
          text += caseBranch.to_vhdl(maxLength)
        end
      end
      decIndentLevel
      text.push(tab("end case;"))
      return text
    end

    def duplicate
      newobj = self.class.new
      newobj.add(@type) if @type
      newobj.add(@expression.duplicate) if @expression
      @caseList.each{|c| newobj.add(c.duplicate)} if @caseList
      @attribute_list.each{|e| newobj.add(e.dup)} if @attribute_list
      return newobj
    end

  end

  ## Implementation of case statement (common case branch base)

  module CaseLabelBase
    def to_s(indent)
      first_line = labelText
      if first_line.length < indent then
        first_line += " " * (indent - first_line.length)
      end
      text = []
      saved_indent = currentIndent
      if indent - saved_indent >= tabStop*9 then
        text.push(first_line)
        incIndentLevel
        text += verilogStatementToStringArray(@statementList)
        setIndent(saved_indent)
      else
        setIndent(indent+1)
        text += verilogStatementToStringArray(@statementList)
        setIndent(saved_indent)
        text[0] = first_line + text[0].gsub(/\s+/," ") if text.length > 0
      end
      return text
    end

    def to_vhdl(indent=0)
      first_line = vhdlLabelText
      if first_line.length < indent then
        first_line += " " * (indent - first_line.length)
      end
      text = []
      saved_indent = currentIndent
  #   if indent - saved_indent >= tabStop*9 then
        text.push(first_line)
        incIndentLevel
        text += vhdlStatementToStringArray(@statementList)
        setIndent(saved_indent)
  #   else
  #     setIndent(indent+1)
  #     text += vhdlStatementToStringArray(@statementList)
  #     setIndent(saved_indent)
  #     text[0] = first_line + text[0].gsub(/\s+/," ") if text.length > 0
  #   end
      return text
    end
  end

  ## Implementation of case statement (case branch)

  module CaseLabelStatement
    include CaseLabelBase

    def addExpression(e)
      @condExpressionList ||= []
      @condExpressionList.push(e)
      e.setParent(self) if e
    end

    def addVhdlRangeDefinition(e)
      addExpression(e)
    end

    def labelText
      tab("#{@condExpressionList.join(',')}:")
    end

    def vhdlLabelText
      tab("when #{@condExpressionList.dup.map!{|e| vhdl(e)}.join('|')} =>")
    end

    def condExpressionList
      @condExpressionList
    end

    def makeConnection(topmodule)
      if @condExpressionList then
        @condExpressionList.each {|expr| expr.makeConnection(topmodule)}
      end
      if @statementList then
        @statementList.each {|st| st.makeConnection(topmodule)}
      end
    end

    def propergateGroup(group)
      if @condExpressionList then
        @condExpressionList.each {|expr| expr.propergateGroup(group)}
      end
      if @statementList then
        @statementList.each {|st| st.propergateGroup(group)}
      end
    end

    def setParentAlwaysBlock(e)
      if @statementList then
        @statementList.each {|st| st.setParentAlwaysBlock(e)}
      end
    end

    def duplicate
      newobj = self.class.new
      @condExpressionList.each{|expr| newobj.add(expr.duplicate)} if @condExpressionList
      @statementList.each{|st| newobj.add(st.duplicate)} if @statementList
      return newobj
    end
  end

  ## Implementation of case statement (default branch)

  module CaseDefaultStatement
    include CaseLabelBase

    def labelText
      tab("default:")
    end

    def vhdlLabelText
      tab("when others =>")
    end

    def makeConnection(topmodule)
      if @statementList then
        @statementList.each {|st| st.makeConnection(topmodule)}
      end
    end

    def propergateGroup(group)
      if @statementList then
        @statementList.each {|st| st.propergateGroup(group)}
      end
    end

    def setParentAlwaysBlock(e)
      if @statementList then
        @statementList.each {|st| st.setParentAlwaysBlock(e)}
      end
    end

    def duplicate
      newobj = self.class.new
      @statementList.each{|st| newobj.add(st.duplicate)} if @statementList
      return newobj
    end
  end

  ## Implementation of while statement

  module WhileStatement

    def addExpression(e)
      @condExpression = e
      e.setParent(self) if e
    end

    def eval(env)
      begin
        while @condExpression.eval(env) != 0 do
          if @statementList then
            @statementList.each {|s| s.eval(env)}
          end
        end
      rescue LoopExit
      end
      return nil
    end

    def makeConnection(topmodule)
      # Begin
      @condExpression.makeConnection(topmodule) if @condExpression
      # TODO: End of section added for Obfuscation. Note that check_design now reports errors for for-loop variables
      if @statementList then
        @statementList.each {|statement| statement.makeConnection(topmodule)}
      end
      # TODO: End of section added for Obfuscation (to rename loop variables). Are there any other side effects?

      env = topmodule.evalEnv

      if @condExpression then
        while @condExpression.eval(env) != 0 do
          if @statementList then
            @statementList.each {|statement| statement.makeConnection(topmodule)}
          end
        end
      end
    end

    def propergateGroup(group)
      @condExpression.propergateGroup(group) if @condExpression
      if @statementList then
        @statementList.each {|st| st.propergateGroup(group)}
      end
    end

    def setParentAlwaysBlock(e)
      @condExpression.setParentAlwaysBlock(e) if @condExpression
      if @statementList then
        @statementList.each {|st| st.setParentAlwaysBlock(e)}
      end
    end

    def to_s
      first_line = tab("while(#{@condExpression}".sub(/;$/,")").gsub(/\s+/," "))
      text = []
      text += verilogStatementToStringArray(@statementList)
      if text.length > 0 then
        text[0] = first_line + text[0].gsub(/\s+/," ") 
      else
        text.push(first_line + @statementList.to_s)
      end
      return text
    end

    def to_vhdl
      text = []
      text.push(tab("while #{vhdl(@condExpression)} loop"))
      text += vhdlStatementToStringArray(@statementList)
      text.push(tab("end loop;"))
      return text
    end

    def duplicate
      newobj = self.class.new
      newobj.add(@condExpression.duplicate) if @condExpression
      @statementList.each{|st| newobj.add(st.duplicate)} if @statementList
      return newobj
    end
  end

  ## Implementation of begin .. end block

  module BeginBlock
    def eval(env)
      env = evalEnv || env  # Prefer own environment
      if @statementList then
        @statementList.each {|s| s.eval(env)}
      end
      return nil
    end

    def makeConnection(topmodule)
      if @statementList then
        @statementList.each {|st| st.makeConnection(topmodule)}
      end
    end

    def propergateGroup(group)
      if @statementList then
        @statementList.each {|st| st.propergateGroup(group)}
      end
    end

    def setParentAlwaysBlock(e)
      if @statementList then
        @statementList.each {|st| st.setParentAlwaysBlock(e)}
      end
    end

    def to_s
      text = []
      if @name then
        text = [tab("begin : #{@name}")]
      else
        text = [tab("begin")]
      end
      incIndentLevel
      text += verilogStatementToStringArray(@statementList)
      decIndentLevel

      text.push(tab("end"))
      return text
    end

    def to_vhdl
      text = []
      #text = [tab("begin")]
      incIndentLevel
      text += vhdlStatementToStringArray(@statementList)
      decIndentLevel

      #text.push(tab("end"))
      return text
    end

    def duplicate
      newobj = self.class.new
      newobj.add(@name.dup) if @name
      @statementList.each{|st| newobj.add(st.duplicate)} if @statementList
      return newobj
    end
  end

  ## return statement inside a function/task

  module ReturnStatement
    include VariableAccess

    def addExpression(e)
      @expression = e
      e.setParent(self) if e
    end

    def to_s
      tab("return #{@expression};")
    end

    def to_vhdl
      tab("return #{vhdl(@expression)};")
    end


    def eval(env)
      value = nil
      if @expression then
        value = @expression.eval(env)
        #funcName = getVariableValue(env, FunctionBlock.FunctionName())
        #env.setConstantValue(funcName, value)
      end
      raise VerilogAbortException.new(value, "abort by return statement")
    end

    def duplicate
      newobj = self.class.new
      newobj.add(@expression.duplicate) if @expression
      return newobj
    end
  end

  module NullStatement
    def to_vhdl
      tab("null;")
    end

    def duplicate
      self.dup
    end
  end


  module ExitStatement
    def addExpression(e)
      @expression = e;
    end

    def to_vhdl
      if @expression then
        when_clause = " when #{vhdl(@expression)}"
      else
        when_clause = ""
      end

      tab("exit #{@name}#{when_clause};")
    end

    def duplicate
      newobj = self.class.new
      newobj.add(@name.dup) if @name
      newobj.add(@expression.duplicate) if @expression
      return newobj
    end
  end

  module NextStatement
    def to_vhdl
      tab("next;")
    end

    def duplicate
      self.dup
    end
  end

  module WaitStatement
    def to_vhdl
      tab("wait;")
    end

    def duplicate
      self.dup
    end
  end
end
