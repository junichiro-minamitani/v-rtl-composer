# Copyright (c) 2017-2026 Junichiro Minamitani
# Supported by Verification Technology Inc.

module VRtlComposer
  module Connectable

    def addConnection(n)
      connect(n)
    end

    def connect(net)
      if net.is_a?(Connection) then
        net.connect(self)
        @connectedNet = net
      end
    end

    def disconnect
      if @connectedNet then
        @connectedNet.disconnect(self)
        @connectedNet = nil
      end
    end

    def connectedNet
      @connectedNet
    end

    def setContinuousAssignment
      @continuousAssignment = true
    end

    def setProceduralAssignment
      @proceduralAssignment = true
    end

    def setInitialValueAssignment
      @initialValueAssignment = true
    end

    def setInstanceOutputPort
      @instanceOutputPort = true
    end

    def getContinuousAssignment
      @continuousAssignment
    end

    def getProceduralAssignment
      @proceduralAssignment
    end

    def getInstanceOutputPort
      @instanceOutputPort
    end

    def getInitialValueAssignment
      @initialValueAssignment
    end


    def getAssignType
      type = ""
      type += ", continuous_assignment" if @continuousAssignment
      type += ", procedural_sssignment" if @proceduralAssignment
      type += ", instance_output_port" if @instanceOutputPort
      type += ", initial_value_assignemt" if @initialValueAssignment
      type
    end

    def setParentAlwaysBlock(e)
      @parentAlwaysBlock = e
    end

    def getParentAlwaysBlock
      @parentAlwaysBlock
    end

    def makeConnection(topmodule)
      if vdef = topmodule.findVariableByName(@name) then
        if @elementSelectList && !@bitSelect then
          if vdef.arrayDimension < @elementSelectList.length then
            @bitSelect = @elementSelectList.pop
            @elementSelectList = nil if @elementSelectList.length == 0
          end
        end
      end

      if @bitSelect then
        @bitSelect.leftSide.makeConnection(topmodule) if @bitSelect.leftSide
        @bitSelect.rightSide.makeConnection(topmodule) if @bitSelect.rightSide
      end

      if @elementSelectList then
        @elementSelectList.each do |elementSelector|
          begin
            elementName = "#{@name}[#{elementSelector.index(topmodule.evalEnv)}]"
            if net = topmodule.findConnectionByName(elementName) then
              connect(net)
              # Since this is an array index expression, only leftSide is needed
              elementSelector.leftSide.makeConnection(topmodule)
            else
              # TODO: In EventLoopCompressionUnit's nested for-loop, a warning (referencing beyond array bounds) occurs during obfuscation for an unknown reason; commented out as a workaround
              #errorMessage("Connection '#{elementName}' is not found at line #{sourceLineNumber} of file '#{sourceFileName}'")
            end

          rescue VerilogNotConstantExpression
            env = topmodule.evalEnv
            if vdef = env.findVariableByName(@name) then
              vdef.array.range(env).each do |index|
                elementName = "#{@name}[#{index}]"
                if net = topmodule.findConnectionByName(elementName) then
                  connect(net)
                else
                  errorMessage("Connection '#{elementName}' is not found at line #{sourceLineNumber} of file '#{sourceFileName}'")
                end
              end
              # Since this is an array index expression, only leftSide is needed
              elementSelector.leftSide.makeConnection(topmodule)
            else
              errorMessage("Variable '#{@name}' declaration is not found at line #{sourceLineNumber} of file '#{sourceFileName}'")
            end
          rescue VerilogImplementationError => e
            # TODO: Unable to suppress errors from VHDL for-loop variables, so catch the exception here
            errorMessage(e.to_s)
          end
        end
      else
        if net = topmodule.findConnectionByName(@name) then
          connect(net)
        elsif !topmodule.getConstantValueByName(@name) then
          # In VHDL(?), many for-loop variables clutter the log, so suppress warnings for integer constants
          errorMessage("Connection '#{@name}' is not found at line #{sourceLineNumber} of file '#{sourceFileName}'")
        end
      end
    end

    def errorMessage(msg)
      printWarning(msg)
    end

  end
end
