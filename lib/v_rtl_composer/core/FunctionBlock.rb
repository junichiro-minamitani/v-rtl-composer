# Copyright (c) 2017-2026 Junichiro Minamitani
# Supported by Verification Technology Inc.

module VRtlComposer
  class FunctionBlock < VerilogObject
    include ProceduralVariableDeclaration
    include ProceduralStatement

    def addVerilogToken(e)
      if e.match?(:automatic) then
        @automatic = e.value
      end
    end

    def addSymbol(e)
      @func_kind = "#{e} "
    end

    def addFunctionReturnType(e)
      @returnType = e
    end

    def addPortDeclaration(e)
      addFunctionPort(e)
    end

    def addFunctionPort(e)
      @portList ||= []
      @portList.push(e)
      addVariable(e)
      e.setParent(self)
    end

    def addParameter(e)
      # VHDL only? In a constant declaration (localparam), the RHS may reference port_name'length, so register it as a variable to allow looking up its declaration
      # For constant declarations inside a function, the RHS may use a top-level generic before FunctionBlock is added to the top module, causing an unresolved name error
      #addLocalParam(e)
      addVariable(e)
      addStatement(e)
    end

    def addProcReturnStatement(e)
      # Not supported in Verilog, so VHDL only?
      addStatement(e)
    end

    def portList
      @portList
    end

    def statementList
      @statementList
    end


    def to_s
      text = []
      text.push(tab("function #{@automatic} #{@returnType} #{@name} (#{@portList.join(',')});"))
      text = joinLines(text)
      incIndentLevel
      if @statementList then
        @statementList.each do |s| 
          if s.is_a?(VariableDeclaration) || s.is_a?(PortDeclaration) then
            text.push(s.to_s+";")
          else
            text.push(s.to_s)
          end
        end
      end
      decIndentLevel
      text.push(tab("endfunction"))
      return text
    end

    def to_vhdl
      text = []
      header = "#{@func_kind}function #{@name} (#{@portList && @portList.dup.map!{|p| vhdl(p)}.join(';')}) return #{vhdl(@returnType)}"
      if @statementList then
        header += " is"
        text.push(tab(header))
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
        text.push(tab("end function #{@name};"))
      else
        header += ";"
        text.push(tab(header))
      end
      return text
    end

    def expand(env)
      return []
    end

    def bitWidth(env)
      if @returnType then
        return @returnType.bitWidth(env)
      else
        return 1
      end
    end

    def validBitMask(env)
      if @returnType then
        return @returnType.validBitMask(env)
      else
        return 1
      end
    end

    def self.FunctionName
      "*function-name*"
    end

    def eval(argValueList, parentEnv=nil)
      # Reuse the local environment without copying, so its contents are overwritten on each call
      unless @evalEnv then
  	    @evalEnv = EvalEnvironment.new
  	    @evalEnv.setParent(self)
      end
      env = @evalEnv

      # Copy constants from the global environment
      if @parent then
        @parent.evalEnv.eachConstantValue do |name,value| 
          unless env.getConstantValueByName(name) then # Do not copy if a local constant has the same name (call env.getConstantValueByName() directly to access only the local environment)
            env.setConstantValue(name, value)
          end
        end
      end
      # Arguments
      if argValueList && @portList then 
        if argValueList.length == @portList.length then 
          @portList.length.times do |i| 
            env.setConstantValue(@portList[i].name, argValueList[i]) 
          end
        else 
          raise VerilogImplementationError.new("function #{@name} argument mismatch, definition ports=#{@portList.length}, call arguments=#{argValueList.length}")
        end
      elsif argValueList || @portList then
        raise VerilogImplementationError.new("function #{@name} argument mismatch")
      end
      env.setConstantValue(FunctionBlock.FunctionName, @name)  # Function return value: call env.setConstantValue() directly on the local environment
      env.setConstantValue(@name, 0)  # Initial (dummy) value for the function return value

      begin
        if @statementList then
          @statementList.each do |statement|
            statement.eval(env) unless statement.is_a?(VariableDeclaration)
          end
        end
      rescue VerilogAbortException => e
        # When returning via a return statement
        return e.value

      end

      return env.getConstantValueByName(@name)  # Function return value: call env.getConstantValueByName() directly on the local environment
    end

    def makeConnection(topmodule)
      if @returnType && @returnType.bitRange then
        @returnType.bitRange.leftSide.makeConnection(topmodule)  if @returnType.bitRange.leftSide
        @returnType.bitRange.rightSide.makeConnection(topmodule) if @returnType.bitRange.rightSide
      end

      if @portList then
        @portList.each do |arg| 
          if connection = topmodule.findConnectionByName(arg.name) then
            connection.connect(arg)
          else
            topmodule.addVariable(arg)
            topmodule.addConnection(Connection.new(arg))
          end
          if arg.bitRange then
            arg.bitRange.leftSide.makeConnection(topmodule)  if arg.bitRange.leftSide
            arg.bitRange.rightSide.makeConnection(topmodule) if arg.bitRange.rightSide
          end
        end
      end

      if @statementList then
        @statementList.each do |statement| 
          if statement.is_a?(VariableDeclaration) then
            if connection = topmodule.findConnectionByName(statement.name) then
              connection.connect(statement)
            else
              topmodule.add(Connection.new(statement))
              end
          else
            statement.makeConnection(topmodule) if statement
          end
        end
      end
    end

    def duplicate
      newobj = FunctionBlock.new(@name.dup)
      newobj.add(VerilogToken.new(:automatic)) if @automatic
      newobj.add(@func_kind.gsub(" ","").intern) if @func_kind
      newobj.add(@returnType.duplicate) if @returnType
      @portList.each{|port| newobj.add(port.duplicate)} if @portList
      @statementList.each{|statement| newobj.add(statement.duplicate)} if @statementList
      return newobj
    end


  end
end
