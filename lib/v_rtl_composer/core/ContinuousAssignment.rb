# Copyright (c) 2017-2026 Junichiro Minamitani
# Supported by Verification Technology Inc.

module VRtlComposer
  class ContinuousAssignment < VerilogObject
    include Groupable

    def addLhsExpression(e)
      @lhs = e
      add(@lhs.to_s)
      e.setParent(self)
    end

    def addExpression(e)
      @expression = e
      e.setParent(self)
    end

    def lhs
      @lhs
    end

    def expression
      @expression
    end

    def addVhdlAssignmentDelay(e)
      @delay = e
    end

    def to_s
      tab("assign #{@lhs} = #{@expression}")
    end

    def to_vhdl
      tab("#{vhdl(@lhs)} <= #{vhdl(@expression)}#{vhdl(@delay)}")
    end

    def expand(env)
      newobj = ContinuousAssignment.new
      newobj.add(@lhs.expand(env)) if @lhs
      newobj.add(@expression.expand(env)) if @expression
      return [newobj]
    end

    def makeConnection(topmodule=nil)
      topmodule = parent unless topmodule
      if @lhs then
        @lhs.setContinuousAssignment
        @lhs.makeConnection(topmodule) 
      end
      @expression.makeConnection(topmodule) if @expression
    end

    def propergateGroup(group)
      @lhs.propergateGroup(group) if @lhs
      @expression.propergateGroup(group) if @expression
    end

    def duplicate
      newobj = ContinuousAssignment.new
      newobj.add(@lhs.duplicate) if @lhs
      newobj.add(@expression.duplicate) if @expression
      return newobj
    end

  end
end
