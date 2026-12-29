# Copyright (c) 2017-2026 Junichiro Minamitani
# Supported by Verification Technology Inc.

module VRtlComposer
  class SyntaxRuleBase

    def self.setInput(lex)
      className = VerilogLex
      if lex.instance_of?(className) || lex.instance_of?(VhdlLex) || lex.instance_of?(SystemCLex) then
        @@lex = lex
      else
        raise VerilogImplementationError.new("argument type must be #{className.to_s}, but argument=#{lex.to_s}:#{lex.class.to_s}")
      end
    end

    def initialize
        @@current_token = nil
    end

    def getNextToken
      @@current_token = @@lex.getNextToken
    end

    def fileName
      return @@lex.fileName
    end

    def lineNumber
      return @@lex.lineNumber
    end

    def currentLine
      return @@lex.currentLine
    end


    def token_match(expected)
      return @@current_token.match?(expected)
    end

    def current_token
      return @@current_token
    end

    def clause_check(e)
      if e.kind_of?(SyntaxRuleBase) then
        return e
      else
        raise VerilogImplementationError.new("argument type must be SyntaxRuleBase, but argument=#{e.to_s}:#{e.class.to_s}")
      end
    end

    def clause_list_check(list)
      if list.instance_of?(Array) then
        list.each do |e|
          if !e.kind_of?(SyntaxRuleBase) then
            raise VerilogImplementationError.new("argument type must be Array<SyntaxRuleBase>, but argument=#{e.to_s}:#{e.class.to_s}")
          end
        end
        return list
      else
        raise VerilogImplementationError.new("argument type must be Array<SyntaxRuleBase>, but argument=#{list.to_s}:#{list.class.to_s}")
      end
    end

    def syntaxError(expected=nil)
      if expected then
        raise VerilogSyntaxError.new("Syntax error at '#{@@current_token.text}', expect '#{expected}'" + (lineNumber ? " at line #{lineNumber} '#{currentLine.chomp}' of file '#{fileName}'" : ""))
      else
        raise VerilogSyntaxError.new("Syntax error at '#{@@current_token.text}'" + (lineNumber ? " at line #{lineNumber} '#{currentLine.chomp}' of file '#{fileName}'" : ""))
      end
    end

  end


  class Match < SyntaxRuleBase
    def initialize(token, &action)
      if token.instance_of?(Symbol) then
        @expected = token
        @action = action
      else
        raise VerilogImplementationError.new("argument type must be Symbol, but argument=#{token.to_s}:#{token.class.to_s}")
      end
    end

    def match?
      return token_match(@expected)
    end

    def exec
      if match? then
        @action.call if @action
        getNextToken
      else
        syntaxError(@expected)
      end
    end
  end



  class Equal < Match
    def exec
      if match? then
        @action.call if @action
      else
        syntaxError(@expected)
      end
    end
  end



  class Nop < SyntaxRuleBase
    def initialize(&action)
      @action = action
    end

    def match?
      return true
    end

    def exec
      @action.call if @action
    end

  end



  class Sequence < SyntaxRuleBase
    def initialize(*clauseList, &action)
      @clause_list = clause_list_check(clauseList)
      @action = action
    end

    def match?
      return @clause_list.first.match?
    end

    def exec
      @clause_list.each {|clause| clause.exec}
      @action.call if @action
    end

    def addClauseList(*clauseList)
      @clause_list = clause_list_check(clauseList)
    end
  end



  class Any < SyntaxRuleBase
    def initialize(*clauseList, &action)
      @clause_list = clause_list_check(clauseList)
      @action = action
    end

    def match?
      @clause_list.each do |clause|
        if clause.match? then
          return true
        end
      end
      return false
    end

    def exec
      @clause_list.each do |clause|
        if clause.match? then
          clause.exec
          @action.call if @action
          return
        end
      end
      syntaxError
    end

    def addClauseList(*clauseList)
      @clause_list = clause_list_check(clauseList)
    end
  end



  class If < SyntaxRuleBase
    def initialize(cond, *clauseList, &action)
      @condition = clause_check(cond)
      @clause_list = clause_list_check(clauseList)
      @action = action
    end

    def match?
      return true
      # Since If skips execution when its condition is not met, it can always return true
      # Use Any when an else branch check is required
      #return @condition.match?
    end

    def exec
      if  @condition.match? then
        @condition.exec
        @clause_list.each {|clause| clause.exec}
        @action.call if @action
      end
    end
  end



  class While < SyntaxRuleBase
    def initialize(cond, *clauseList, &action)
      @condition = clause_check(cond)
      @clause_list = clause_list_check(clauseList)
      @action = action
    end

    def match?
      return @condition.match?
    end

    def exec
      while match?
        @condition.exec
        @clause_list.each {|clause| clause.exec}
      end
      @action.call if @action
    end
  end


  class RecursiveWhile < SyntaxRuleBase
    def initialize(clause1, clause2, &action)
      if clause1.instance_of?(Array) then
          @clause1 = clause_list_check(clause1)
      else
          @clause1 = [clause_check(clause1)]
      end
      if clause2.instance_of?(Array) then
          @clause2 = clause_list_check(clause2)
      else
          @clause2 = [clause_check(clause2)]
      end
      @action = action
    end

    def match?
      return @clause1.first.match? 
    end

    def exec
      if match? then
        @clause1.each {|clause| clause.exec}
        exec
        @action.call if @action
      else
        @clause2.each {|clause| clause.exec}
      end
    end
  end
end
