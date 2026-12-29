# Copyright (c) 2017-2026 Junichiro Minamitani
# Supported by Verification Technology Inc.

module VRtlComposer
  class Connection < VerilogObject

    def setDeclaration(e)
      if e then
        @declaration = e
        addString(e.name)
        if e.is_a?(PortDeclaration) then
          addSymbol(e.direction)
          addSymbol(e.varType)
          @leaveOpen = e.leaveOpen?
        end
        if e.is_a?(Reg) ||  e.is_a?(PortDeclaration) then
          addBitRangeDefinition(e.bitRange)
          addSymbol(e.signed)
        end
        if e.is_a?(IntegerDeclaration) then
          addArrayDefinition(e.array)
        end
        if e.is_a?(FunctionBlock) then
          addBitRangeDefinition(e.bitRange)
        end
      end
    end

    def declaration
      @declaration
    end

    def addSymbol(e)
      case e
      when :input, :output, :inout
        @direction = e
      when :signed 
        @signed = e
      when :reg, :wire, :integer, :logic
        @varType = e
      end
    end

    def direction
      @direction
    end

    def signed
      @signed
    end

    def varType
      @varType
    end

    def addBitRangeDefinition(e)
      @bitRange = e
    end

    def bitRange
      @bitRange
    end

    def addArrayDefinition(e)
      @array = e
    end

    def array
      @array
    end

    def arrayDimension
      @array ? 1 : 0
    end

    def bitWidth(env=nil)
      env ||= parent.evalEnv
      if @bitRange then
        @bitRange.bitWidth(env)
      else
        1
      end
    end

    def addReg(e)
      setDeclaration(e)
      @varType = :reg
    end

    def addIntegerDeclaration(e)
      setDeclaration(e)
      @varType = :integer
    end

    def addGenvarDeclaration(e)
      setDeclaration(e)
      @varType = :genvar
    end

    def addWire(e)
      setDeclaration(e)
      @varType = :wire
    end

    def addLogic(e)
      setDeclaration(e)
      @varType = :logic
    end

    def addVhdlSignal(e)
      setDeclaration(e)
      @varType = :logic
    end

    def addVhdlVariable(e)
      setDeclaration(e)
      @varType = :logic
    end

    def addModuleParameter(e)
      setDeclaration(e)
      @varType = :module_parameter
    end

    def addParameter(e)
      setDeclaration(e)
      @varType = :parameter
    end

    def addVhdlConstant(e)
      addParameter(e)
    end

    def addLocalParam(e)
      setDeclaration(e)
      @varType = :localparam
    end

    def addPortDeclaration(e)
      setDeclaration(e)
      connect(e)
      @modulePort = e
    end

    def addModulePort(e)
      setDeclaration(e)
      connect(e)
      @modulePort = e
    end

    def leaveOpen
      @leaveOpen
    end

    def addConnection(e)
      @modulePort ||= e.modulePort()
      @declaration ||= e.declaration()
      @direction ||= e.direction
      @signed ||= e.signed
      @varType ||= e.varType
      @bitRange ||= e.bitRange
      @array ||= e.array
      @leaveOpen ||= e.leaveOpen()
    end

    def dup
      obj = Connection.new(@name)
      obj.add(@bitRange) if @bitRange
      obj.add(@varType) if @varType
      obj.add(@array) if @array
      return obj
    end

    def connect(e)
      if e.is_a?(Connectable) then
        @connectList ||= []
        if !(i = @connectList.index(e)) then
          @connectList.push(e)
        elsif @connectList[i] != e then
          raise VerilogImplementationError.new("'#{self}': connect duplicated #{e}")
          #@connectList[i] = e
        end
      else
        raise VerilogImplementationError.new("'#{self}': can not connect #{e}")
      end
    end

    def disconnect(e)
      if e.is_a?(Connectable) && @connectList then
        @connectList.delete(e)
      end
    end

    def connectList
      @connectList
    end

    def setConnectList(e)
      @connectList
    end

    def modulePort
      @modulePort
    end


    def connectedFanInList
      result = []
      if @connectList then
        @connectList.each {|c| result.push(c) unless c.drive?}
      end
      return result
    end

    def connectedFanOutList
      result = []
      if @connectList then
        @connectList.each {|c| result.push(c) if c.drive?}
      end
      return result
    end

    def portToOneDestination?
      if @modulePort && @connectList && @connectList.length == 2 then
        return true
      else
        return false
      end
    end

    def rename(newName)
      if newName.is_a?(String) then
        @name = newName
        if @connectList then
          @connectList.each {|v| v.addString(newName)}
        end
        if @declaration then
          @declaration.addString(newName)
        end
      end
    end

    def check(env)
      # Check variable declaration existence
      unless @declaration then
        errorMessage("Connection '#{@name}' is not declared")
      end
      # Check for conflicting reg/wire/integer/etc. types
      if @direction == :input && (@varType == :reg || @varType == :integer || @varType == :module_parameter || @varType == :parameter || @varType == :localparam) then
        errorMessage("Connection '#{@name}' invalid signal type")
      end
      # Check for unconnected / open nets
      unless @connectList then
        errorMessage("Connection '#{@name}' connection open") unless @varType == :module_parameter || @varType == :parameter || @varType == :localparam
        return
      end
      # TODO: Connection check for VHDL constants is not yet supported
      if @declaration.is_a?(VhdlConstant) then
        return
      end
      # Check connection count
      # Check fan-in / fan-out consistency
      # Check per-bit fan-in / fan-out consistency
      (driverCount, readerCount, bidirCount, writeBitPattern, readBitPattern, continuousWriteBitPattern, proceduralWriteBitPattern, initializeBitPattern) = readerDriverCountPerBit(env, true)
      saved_readBitPattern = readBitPattern

      if @leaveOpen then
        # @leaveOpen is only true for ModulePort, so one PortDeclaration is already connected; count > 1 is an error
        if readerCount + driverCount + bidirCount > 1 then
          errorMessage("Connection '#{@name}' must leave open, but drive=#{driverCount}, read=#{readerCount}, bidir=#{bidirCount}")
        end
        return
      else
        if readerCount + driverCount + bidirCount == 0 then
          errorMessage("Connection '#{@name}' is not used")
          return
        end
      end

      if bidirCount > 0 && driverCount > 0 then
        errorMessage("Connection '#{@name}' has multiple drivers output=#{driverCount} inout=#{bidirCount}")
      end

      if @varType == :reg && continuousWriteBitPattern != 0 then
        errorMessage("Connection '#{@name}' is 'reg' type, but driving by continuous assignment")
      elsif @varType == :wire && proceduralWriteBitPattern != 0 then
        errorMessage("Connection '#{@name}' is 'wire' type, but driving by procedural assignment")
      elsif continuousWriteBitPattern != 0 && proceduralWriteBitPattern != 0 then
        errorMessage("Connection '#{@name}' has continuous assignment and procedural assignment")
      end

      if (inconsistent_bits = writeBitPattern ^ readBitPattern) != 0 then
        index = 0
        right = 0
        left = 0
        state = false

        dispBitMismatchError = Proc.new{
          if @declaration.is_a?(VhdlTypeExtensionModule) && @declaration.recordType? then
            member_list = @declaration.getRecordMemberString(left, right)
            if member_list.nil? || member_list.empty? then
                if state == :write then
                  errorMessage("Connection '#{@name}' is not used (write only)")
                elsif state == :read then
                  errorMessage("Connection '#{@name}' does not have driver (read only)")
                end
            else
              member_list.each do |member_name|
                if state == :write then
                  errorMessage("Connection '#{@name}.#{member_name}' is not used (write only)")
                elsif state == :read then
                  errorMessage("Connection '#{@name}.#{member_name}' does not have driver (read only)")
                end
              end
            end
          else
            bit_position_string = ""
            if left == right then

              if left == 0 && right == 0 && !@bitRange && inconsistent_bits == 0 then
                bit_position_string = ""
              else
                bit_position_string = "[#{right}]"
              end
            else
              bit_position_string = "[#{left}:#{right}]"
            end
            if state == :write then
              errorMessage("Connection '#{@name}#{bit_position_string}' is not used (write only)")
            elsif state == :read then
              errorMessage("Connection '#{@name}#{bit_position_string}' does not have driver (read only)")
            end
          end
        }


        while inconsistent_bits != 0 do
          if inconsistent_bits[0] == 1 then
            if writeBitPattern[0] == 1 then
              if !state then
                left = index
                right = index
              elsif state != :write then
                left = index
                dispBitMismatchError.call
              else
                left = index
              end
              state = :write
            elsif readBitPattern[0] == 1 then
              if !state then
                left = index
                right = index
              elsif state != :read then
                left = index
                dispBitMismatchError.call
              else
                left = index
              end
              state = :read
            end
          else
            dispBitMismatchError.call if state
            state = false
          end
          inconsistent_bits >>= 1
          writeBitPattern >>= 1
          readBitPattern >>= 1
          index += 1
        end
        dispBitMismatchError.call if state
      end

      if initializeBitPattern != 0 then
        if (inconsistent_bits = initializeBitPattern ^ saved_readBitPattern) != 0 then
          errorMessage("Connection '#{@name}' have initial value assignment, but bit width mismatch")
        end
      end

    end

    ## Per-bit read/write check

    def readerDriverCountPerBit(env, portCheckEnable)
      readerCount = 0
      driverCount = 0
      bidirCount = 0
      writeBitPattern = 0
      readBitPattern = 0

      continuousWriteBitPattern = 0
      proceduralWriteBitPattern = 0
      proceduralWriteBitPatternByAlwaysBlock = {}
      initializeBitPattern = 0
      initializeBitPatternByBlock = {}

      if @varType == :module_parameter || @varType == :parameter || @varType == :localparam then
        driverCount += 1
        writeBitPattern = @declaration.validBitMask(env)
      end
      @connectList.each do |ref|
        if ref.is_a?(VariableReference) || ref.is_a?(SensitivityVariable) then
          dir = :reader
        elsif ref.is_a?(LhsVariable) then
          if ref.getContinuousAssignment then
            dir = :continuous_assign
          elsif ref.getProceduralAssignment then
            dir = :procedural_assign
          elsif ref.getInstanceOutputPort then
            dir = :continuous_assign
          elsif ref.getInitialValueAssignment then
            dir = :initialize_assign
          else
            dir = nil
            errorMessage("Connection '#{@name}' error type:'#{ref}'")
          end
        elsif ref.is_a?(ExpressionInDeclaration) then
          if ref.getContinuousAssignment then
            dir = :continuous_assign
          elsif ref.getProceduralAssignment then
            dir = :initialize_assign
          elsif ref.getInstanceOutputPort then
            dir = :continuous_assign
          else
            dir = nil
            errorMessage("Connection '#{@name}' error type:'#{ref}'")
          end
        elsif portCheckEnable && (ref.is_a?(ModulePort) || ref.is_a?(PortDeclaration)) then
          if ref.direction == :input then
            dir = :continuous_assign
          elsif ref.direction == :output then
            dir = :reader
          elsif ref.direction == :inout then
            dir = :bidir
          end
        end

        case dir

        when :continuous_assign
          driveBitPattern = ref.validBitMask(env)
          if (writeBitPattern & driveBitPattern) != 0 then
            errorMessage("Connection '#{@name}' has multiple continuous assignments:'#{ref}'")
          end
          driverCount += 1
          writeBitPattern |= driveBitPattern
          continuousWriteBitPattern |= driveBitPattern

        when :procedural_assign
          parentAlwaysBlock = ref.getParentAlwaysBlock
          driveBitPattern = ref.validBitMask(env)
          driverCount += 1
          writeBitPattern |= driveBitPattern
          proceduralWriteBitPattern |= driveBitPattern
          proceduralWriteBitPatternByAlwaysBlock[parentAlwaysBlock] ||= 0
          proceduralWriteBitPatternByAlwaysBlock[parentAlwaysBlock] |= driveBitPattern

          proceduralWriteBitPatternByAlwaysBlock.each do |otherAlwaysBlock, otherBlock_assignment|
            if otherAlwaysBlock != parentAlwaysBlock then
              if (otherBlock_assignment & driveBitPattern) != 0 then
                errorMessage("Connection '#{@name}' has assignments in multiple always blocks:'#{ref}'")
              end
            end
          end

        when :initialize_assign
          driveBitPattern = ref.validBitMask(env)
          parentBlock = ref.getParentAlwaysBlock
          if initializeBitPattern == 0 then
            unless (@declaration.is_a?(ModuleParameter) || @declaration.is_a?(Parameter) || @declaration.is_a?(VhdlConstant))  then
              errorMessage("Initial value assignment:'#{@name}'")
            end
          else
            initializeBitPatternByBlock.each do |otherBlock, otherBlock_assignment|
              if otherBlock != parentBlock then
                if (otherBlock_assignment & driveBitPattern) != 0 then
                  errorMessage("Connection '#{@name}' has multiple initial value assignment")
                end
              else
                # TODO: Intended to handle multiple assignments within the same initial block (e.g. inside a for loop); treat multiple assignments as variable writes
                writeBitPattern |= initializeBitPattern
                proceduralWriteBitPatternByAlwaysBlock[parentBlock] ||= 0
                proceduralWriteBitPattern |= initializeBitPattern
              end
            end
          end
          initializeBitPatternByBlock[parentBlock] = driveBitPattern
          initializeBitPattern |= driveBitPattern

        when :reader
          readerCount += 1
          readBitPattern |= ref.validBitMask(env)

        when :bidir
          bidirCount += 1
          bitPattern = ref.validBitMask(env)
          writeBitPattern |= bitPattern
          readBitPattern |= bitPattern
        end
      end
      return driverCount, readerCount, bidirCount, writeBitPattern, readBitPattern, continuousWriteBitPattern, proceduralWriteBitPattern, initializeBitPattern
    end

    def errorMessage(msg)
      printWarning(msg)
    end

    ## Create Connections split by group

    def splitIntoGroup(env)
      top_connectList = nil
      connectList_by_group = {}

      if @connectList then
        @connectList.each do |item|
          if group = item.group then
            clist = (connectList_by_group[group] || [])
            clist.push(item)
            connectList_by_group[group] = clist
          else
            top_connectList ||= []
            top_connectList.push(item)
          end
        end
      end

      result = nil

      if connectList_by_group.length > 0 then
        # Rebuild the original (top-hierarchy) connection
        @connectList = nil
        subConnectOrig = self.dup
        if top_connectList then
          top_connectList.each{|v| connect(v)}
        end

        # Create connections for split nets
        connectList_by_group.each do |group,clist|
          #subconnection = self.dup
          subconnection = subConnectOrig.dup
          clist.each {|v| subconnection.connect(v)}

          if top_connectList || connectList_by_group.length > 1 then
            # No ModulePort is needed when the connection is closed within a submodule
            direction = :input
            clist.each{|item| direction = :output if item.is_a?(LhsVariable)}
            port = subconnection.getModulePort(env)
            port.add(direction)
            subconnection.add(port)
          else
            vdec = subconnection.getDeclaration(env)
            subconnection.add(vdec)
          end
          result = {}
          result[group] = subconnection
        end
      end

      return result
    end

    ## Divide a Connection into top and non-top parts by group

    def divideByGroup(env, groupNamePattern=/.*/)
      top_connectList = nil
      divided_connectList = nil

      if @connectList then
        @connectList.each do |item|
          unless item.is_a?(ModulePort) || item.is_a?(PortDeclaration) then
            group = item.group
            if groupNamePattern =~ group then
              divided_connectList ||= []
              divided_connectList.push(item)
            else
              top_connectList ||= []
              top_connectList.push(item)
            end
          end
        end
      end

      dividedConnection = nil

      if divided_connectList then
        @connectList = nil
        dividedConnection = self.dup
        if @declaration.is_a?(ModuleParameter) || @declaration.is_a?(Parameter) || @declaration.is_a?(VhdlConstant) then
          dividedConnection.add(@declaration)
        end
        # Rebuild the original (top-hierarchy) connection
        if top_connectList then
          top_connectList.each{|v| connect(v)}
        end
        # Create the divided connection
        divided_connectList.each {|v| dividedConnection.connect(v)}
      end

      return dividedConnection
    end

    ## Generate a bit range definition from per-bit read/write information

    def genBitRangeDefinition(bitPattern)
      if bitPattern == 0 then
        return nil
      end
      index = 0
      phase = 0
      msb = 0
      lsb = 0
      while bitPattern != 0 do
        if bitPattern & 0x01 != phase then
          if phase == 0 then
            lsb = index
            phase = 1
          end
        end
        msb = index
        index += 1
        bitPattern >>= 1
      end
      if lsb then
        bitRangeDef = BitRangeDefinition.new
        #if msb != lsb then
          bitRangeDef.add(:":")
          bitRangeDef.add(NumberConstant.new(msb, :integer))
        #end
        bitRangeDef.add(NumberConstant.new(lsb, :integer))
        return bitRangeDef
      else
        return nil
      end
    end

    ## Generate a ModulePort for a split Connection

    def getModulePort(env, dir=nil)
      (driverCount, readerCount, bidirCount, writeBitPattern, readBitPattern, continuousWriteBitPattern, proceduralWriteBitPattern, initializeBitPattern) = readerDriverCountPerBit(env, false)

      port = ModulePort.new(@name)

      if bidirCount > 0 then
        dir ||= :inout
      elsif driverCount > 0 then
        dir ||= :output
      else
        dir ||= :input
      end
      port.add(dir)
      port.add(@signed) if @signed
      port.add(@varType) if @varType && @varType != :wire

      if @bitRange then
        if port.direction == :input then
          bitPattern = readBitPattern & ~writeBitPattern
        elsif port.direction == :output then
          bitPattern = writeBitPattern
        else
          bitPattern = writeBitPattern | readBitPattern
        end
        if bitPattern != 0 then
          port.add(genBitRangeDefinition(bitPattern))
        else
          port = nil
        end
      end
      return port
    end

    ## Generate a wire declaration for a split Connection

    def getDeclaration(env, direction=nil)
      type = (@varType || @modulePort && :wire)
      if type == :wire then
        vdec = Wire.new(@name)
      elsif type == :reg then
        vdec = Reg.new(@name)
      elsif type == :integer then
        vdec = IntegerDeclaration.new(@name)
      elsif type == :module_parameter || type == :parameter then
        vdec = @declaration.dup
      else
        vdec = Wire.new(@name)
      end
      vdec.add(@signed) if @signed

      if @bitRange then
        (driverCount, readerCount, bidirCount, writeBitPattern, readBitPattern, continuousWriteBitPattern, proceduralWriteBitPattern, initializeBitPattern) = readerDriverCountPerBit(env, false)
        bitPattern = writeBitPattern | readBitPattern
        vdec.add(genBitRangeDefinition(bitPattern))
      end
      return vdec
    end

    ## Generate an InstancePort for a split Connection

    def getInstancePort(env)
      net = VariableReference.new(@name)
      port = InstancePort.new(getModulePort(env))
      portBitWidth = port.bitWidth(env)
      if net.bitWidth(env) != portBitWidth then
        if portBitWidth > 1 then
          net.add(BitSelector.new(port.bitRange))
        else
          net.add(BitSelector.new(port.bitRange.rightSide))
        end
      end
      port.add(net)
      if @direction == :output then
        net = LhsVariable.convert(net)
      end
      return port
    end

    ## Return the net's write-side BitRangeDefinition and read-side BitRangeDefinition,
    ## or nil if none exists

    def genBitRangeList(env)
        (driverCount, readerCount, bidirCount, writeBitPattern, readBitPattern, continuousWriteBitPattern, proceduralWriteBitPattern, initializeBitPattern) = readerDriverCountPerBit(env, false)
        return [genBitRangeDefinition(writeBitPattern), genBitRangeDefinition(readBitPattern)]
    end

    def changeName(newName)
      setName(newName)
      if @connectList then
        @connectList.each {|vref| vref.setName(newName)}
      end
      if @modulePort then
        @modulePort.setName(newName)
      end
      if @declaration then
        @declaration.setName(newName)
      end
    end

    def to_s
      clist = ""
      @connectList && clist = @connectList.dup.map!{|e| g=", group=#{e.group}" if e.group; "#<#{e.class}: #{e}#{g}#{e.getAssignType}>"}.join(', ')
      port = (@modulePort && ", port='#{@modulePort}'")
      "#<Connection: #{@name} (#{@direction} #{@varType} #{@signed} #{@bitRange}), connect=[#{clist}], declaration='#{@declaration}'#{port}>"
    end

  end
end
