# Copyright (c) 2017-2026 Junichiro Minamitani
# Supported by Verification Technology Inc.

module VRtlComposer
  class TaskBlock < VerilogObject
    include ProceduralVariableDeclaration
    include ProceduralStatement

    def addVerilogToken(e)
      if e.match?(:automatic) then
        @automatic = e.value
      end
    end

    def addPortDeclaration(e)
      addTaskPort(e)
    end

    def addTaskPort(e)
      @portList ||= []
      @portList.push(e)
    end

    def portList
      @portList
    end

    def statementList
      @statementList
    end

    def to_s
      text = []
      text.push("task #{@automatic} #{@name} (#{@portList.join(',')});")
      @statementList.each {|s| text.push("#{s};")}
      text.push("endtask")
      return text
    end


    def to_vhdl
      text = []
      text.push(tab("procedure #{@name} ("))
      incIndentLevel

      if @portList then
        text << tab(@portList.dup.map!{|p| vhdl(p)}.join(";"))
      end
      decIndentLevel
      if @statementList then
        text.push(tab(")  is"))
        text = joinLines(text)
        incIndentLevel
        @statementList.each do |s| 
          if s.is_a?(VariableDeclaration) || s.is_a?(PortDeclaration) || s.is_a?(VhdlFileDeclaration) || s.is_a?(VhdlBaseClass) then
            text.push(s.to_vhdl+";")
          end
        end
        decIndentLevel
        text.push(tab("begin"))
        incIndentLevel
        @statementList.each do |s| 
          unless s.is_a?(VariableDeclaration) || s.is_a?(PortDeclaration) || s.is_a?(VhdlFileDeclaration) || s.is_a?(VhdlBaseClass) then
            text.push(s.to_vhdl)
          end
        end
        decIndentLevel
        text.push(tab("end procedure #{@name};"))
      else
        text.push(tab(");"))
      end
      return text
    end


    def expand(env)
      return []
    end

    def duplicate
      newobj = TaskBlock.new(@name.dup)
      newobj.add(VerilogToken.new(:automatic)) if @automatic
      @portList.each{|port| newobj.add(port.duplicate)} if @portList
      @statementList.each{|statement| newobj.add(statement.duplicate)} if @statementList
      return newobj
    end
  end
end
