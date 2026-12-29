# Copyright (c) 2017-2026 Junichiro Minamitani
# Supported by Verification Technology Inc.

# VHDL with-select assignment statement

module VRtlComposer
  class VhdlWithAssignment < VerilogObject
    include VariableAccess

    def addLhsExpression(e)
      @lhs = e
    end

    def addExpression(e)
      @expression = e
    end

    def lhs
      @lhs
    end

    def expression
      @expression
    end

    def addVhdlWhenClause(e)
      @whenClauseList ||= []
      @whenClauseList.push(e)
    end

    def to_s
      to_vhdl
    end

    def to_vhdl
      with_select_part = tab("with #{vhdl(@expression)} select")
      incIndentLevel

      if @whenClauseList then
        assign_part = tab("#{vhdl(@lhs)} <= ")
        indent_len = assign_part.length
        text = Array.new(@whenClauseList.length - 1, " "*indent_len)
        text.unshift(assign_part)
        @whenClauseList.each_with_index do |when_clause, i|
          text[i] += vhdl(when_clause)
          text[i] += "," if when_clause != @whenClauseList.last
        end
      else
        text = []
      end
      text.unshift(with_select_part)
      text[-1] += ";"

      decIndentLevel
      return text
    end

    def eval(env)
      value = @expression.eval(env)
      @whenClauseList.each do |when_clause|
        if when_clause.condition.others || when_clause.condition.eval_expression_list(env).include?(value) then
          setVariableValue(env, @lhs.name, when_clause.expression.eval(env))
          return nil
        end
      end
      return nil
    end


    def expand(env)
      newobj = VhdlWithAssignment.new
      newobj.add(@lhs.expand(env)) if @lhs
      newobj.add(@expression.expand(env)) if @expression
      @whenClauseList.each {|when_clause| newobj.add(when_clause.expand(env))} if @whenClauseList
      return [newobj]
    end

    def duplicate
      newobj = VhdlWithAssignment.new
      newobj.add(@lhs.duplicate) if @lhs
      newobj.add(@expression.duplicate) if @expression
      @whenClauseList.each {|when_clause| newobj.add(when_clause.duplicate)} if @whenClauseList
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

    def propergateGroup(group)
      @lhs.propergateGroup(group) if @lhs
      @expression.propergateGroup(group) if @expression
      @whenClauseList.each {|when_clause| when_clause.propergateGroup(group)} if @whenClauseList
    end

    def setParentAlwaysBlock(e)
      @parentAlwaysBlock = e
      @lhs.setParentAlwaysBlock(e) if @lhs
    end

  end

  class VhdlWhenClause < VerilogObject
    def addExpression(e)
      @expression = e
    end

    def expression
      @expression
    end

    def addVhdlWhenClauseCondition(e)
      @condition = e
    end

    def condition
      @condition
    end

    def to_vhdl
      "#{vhdl(@expression)} when #{vhdl(@condition)}"
    end

    def eval(env)
      @expression.eval(env) if @expression
    end

    def expand(env)
      newobj = VhdlWhenClause.new
      newobj.add(@expression.expand(env)) if @expression
      newobj.add(@condition) if @condition
      return newobj
    end

    def duplicate
      newobj = VhdlWhenClause.new
      newobj.add(@expression.duplicate) if @expression
      newobj.add(@condition.duplicate) if @condition
      return newobj
    end


    def makeConnection(topmodule)
      @expression.makeConnection(topmodule) if @expression
    end

    def propergateGroup(group)
      @expression.propergateGroup(group) if @expression
    end
  end

  class VhdlWhenClauseCondition < VerilogObject
    def addExpression(e)
      @expression_list ||= []
      @expression_list.push(e)
    end

    def addVhdlRangeDefinition(e)
      addExpression(e)
    end

    def addSymbol(e)
      @others = e
    end

    def expression_list
      @expression_list
    end

    def others
      @others
    end

    def to_vhdl
      @expression_list && @expression_list.map{|e| vhdl(e)}.join(' | ')  || @others
    end

    def expand(env)
      newobj = VhdlWhenClauseCondition.new
      if @expression_list then
        @expression_list.each{|expr| newobj.add(expr.expand(env))}
      end
      newobj.add(@others) if @others
      newobj
    end

    def duplicate
      newobj = VhdlWhenClauseCondition.new
      if @expression_list then
        @expression_list.each{|expr| newobj.add(expr.duplicate)}
      end
      newobj.add(@others) if @others
      newobj
    end


    def eval_expression_list(env)
      result = []
      if @expression_list then
        @expression_list.each do |expr|
          val = expr.eval(env)
          if val.is_a?(Integer) then
            result.push(val)
          elsif val.is_a?(VhdlRangeDefiniton) then
            result += val.range(env).to_a
          else
            raise VerilogImplementationError.new("#{self.class}:#{__method__}: unsupported #{to_vhdl}")
          end
        end
      end
      result
    end
  end
end
