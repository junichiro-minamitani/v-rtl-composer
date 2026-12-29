# Copyright (c) 2017-2026 Junichiro Minamitani
# Supported by Verification Technology Inc.

module VRtlComposer
  class ModuleRefactoring < HierarchicalOperation

    def initialize(moduleName)
      super(moduleName)
      # Clear modified module tracking
      clearModifyList()
    end

    def set_skip_generate_submodule
      @skipGenerateSubmodule = true
    end

    ## Assign a group name to instance(s)

    def setInstanceGroup(instanceList, group)
      if instanceList.is_a?(Array) then
        instanceList.each{|inst| setInstanceGroup(inst,group)}
      elsif instanceList.is_a?(Regexp) then
        instList = @topModule.findInstanceByName(instanceList)
        unless instList.empty? then
          instList.each {|inst| inst.setGroup(group)}
        else
          raise VerilogImplementationError.new("#{self.class}.setInstanceGroup(): instance is not found")
        end
      elsif instanceList.is_a?(String) then
        if inst = @topModule.findInstanceByName(instanceList) then
          inst.setGroup(group)
        else
          raise VerilogImplementationError.new("#{self.class}.setInstanceGroup(): instance is not found")
        end
      elsif instanceList.is_a?(Instance) then
        instanceList.setGroup(group)
      elsif instanceList.is_a?(HierarchicalInstance) then
        inst = instanceList.findInstance(@topModule)
        inst.setGroup(group)
      end
    end

    ## Collect hierarchical instance info for grouped instances

    def createHierarchicalInstanceList(vmodule, hierInstArray)
      if instList = vmodule.findInstanceByGroup(/.*/) then
        instList.each do |inst| 
          if inst then
            if inst.group then
              @hierarchicalInstanceList.push(HierarchicalInstance.new(hierInstArray + [inst.name]))
            elsif inst.moduleRef then
              createHierarchicalInstanceList(inst.moduleRef, hierInstArray + [inst.name])
            end
          end
        end
      end
    end


    ## Group instances by group name into separate submodules

    def replaceGroupedItemsWithInstance(vmodule, groupNamePattern=/.*/)
      setModify(vmodule)

      if groupNamePattern.is_a?(String) then
        groupNamePattern = Regexp.new("^#{groupNamePattern}$")
      elsif !groupNamePattern.is_a?(Regexp) then
        raise VerilogImplementationError.new("#{self.class}.replaceGroupdItemsWithInstance() wrong argument type = #{groupNamePattern.class}")
      end

      # Create submodules and move instances
      modByName = {}
      instByName = {}
      instParaByName = {}

      if vmodule.statementList then
        # Create group modules
        vmodule.statementList.each do |statement| 
          if statement.is_a?(Groupable) && groupName = statement.group then
            mod = modByName[groupName]
            if groupNamePattern =~ groupName && mod.nil? then
              newModuleName = "#{vmodule.name}_#{groupName}"
              mod = VerilogModule.new(newModuleName)
              modByName[groupName] = mod
              setModify(mod)
            end
          end
        end

        # Instantiate group modules
        modByName.each do|groupName,groupModule| 
          inst = Instance.new(groupModule.name,groupModule.name)
          instByName[groupName] = inst
          vmodule.add(inst)
        end
      end

      # Update connections and generate ports
      if modByName.length > 0 && vmodule.netList then
        removeList = []
        vmodule.netList.each do |net| 
          if splitNet = net.splitIntoGroup(vmodule.evalEnv) then
            splitNet.each do |groupName,connection|
              if mod = modByName[groupName] then
                if net.declaration.is_a?(ModuleParameter) || net.declaration.is_a?(Parameter) then
                  paraDec = net.getDeclaration(vmodule.evalEnv);
                  mod.add(paraDec)
                  if net.connectList || splitNet.length > 1 then
                    if inst = instByName[groupName] then
                      inst.add(InstanceParameter.new(paraDec.name, VariableReference.new(paraDec.name)))
                    end
                  end
                elsif net.connectList || splitNet.length > 1 then
                  # Connected in upper hierarchy
                  # Instance side
                  inst = instByName[groupName]
                  instPort = connection.getInstancePort(vmodule.evalEnv)
                  inst.add(instPort)
                  instPort.makeConnection(vmodule)
                  # Module side
                  port = connection.modulePort
                  mod.add(port)
                else
                  # If connection is closed within the submodule, move only the net declaration
                  mod.add(connection.declaration)
                  removeList.push(net.declaration)
                end
              end
            end
          end
        end
        # Remove moved net declarations (after adding to submodule)
        removeList.each {|vdec| vmodule.remove(vdec)}
      end

      # Move instances into their submodules
      if vmodule.statementList then
        removeList = []
        vmodule.statementList.each do |statement| 
          if statement.is_a?(Groupable) && groupName = statement.group then
            if mod = modByName[groupName] then
              mod.add(statement)
              removeList.push(statement)
            end
          end
        end
        # Remove moved instances (after adding to submodule)
        removeList.each {|inst| vmodule.remove(inst)}
      end

      # Assign group names to the new group instances
      # Done after moving instances so these new instances are not moved as well
      instByName.each{|groupName, inst| inst.setGroup(groupName)}
    end


    ## Remove an instance from the module and return info needed to move it to the upper hierarchy
    ## Prerequisite: setGroup must be called on the instance and connect must be run beforehand

    def moveInstanceOutside(vmodule, inst)
      if inst.is_a?(String) then
        inst = vmodule.findInstanceByName(inst)
      end
      if inst.is_a?(Instance) then
        setModify(vmodule)

        addAssign = []      # Continuous assignments to add to this module
        addPortList = []    # Ports to add to this module
        changeDirectionPortList = [] # Ports whose direction changed
        changeBitWidthPortList = [] # Ports whose bit width changed
        removePortList = [] # Ports to remove from this module
        connectNetList = [] # Connections from this module's ports to split nets
        addParaList = []    # Parameters to copy/move from this module

        ## Generate port name
        generatePortName = lambda {|port_name,width,lsb|
          if width == 1 then
            init_name = "#{port_name}_#{lsb}"
          else
            init_name = "#{port_name}_#{lsb+width-1}_#{lsb}"
          end
          newPortName = init_name
          i = 0
          while vmodule.findPortByName(newPortName) do
            newPortName = "#{init_name}_#{i}"
            i += 1
          end
          newPortName
        }

        # Split and generate nets
        if vmodule.netList then
          vmodule.netList.each do |net| 
            # Original port and variable declaration
            origPort = net.modulePort
            origVdec = net.declaration

            if dividedNet = net.divideByGroup(vmodule.evalEnv) then
                vdec = dividedNet.getDeclaration(vmodule.evalEnv)
                dividedNet.add(vdec)

                if net.connectList && net.connectList.length > 0 then
                  #
                  # Connections remain in the current hierarchy
                  #
                  if origVdec.is_a?(ModuleParameter) || origVdec.is_a?(Parameter) then
                    # Copy parameter
                    addParaList.push([vdec, dividedNet])

                  elsif origPort then
                    #
                    # A port exists on the net
                    #
                    origPortLsb = origPort.lsb(vmodule.evalEnv)
                    origPortBitWidth = origPort.bitWidth(vmodule.evalEnv)

                    # Port for connections remaining in the current hierarchy
                    port = net.getModulePort(vmodule.evalEnv, origPort.direction)
                    portLsb = port.lsb(vmodule.evalEnv)
                    portBitWidth = port.bitWidth(vmodule.evalEnv)
                    lsbOffset = portLsb - origPortLsb

                    # Input ports may undergo bit width changes only
                    # Output ports may undergo bit width changes, or partial output->input conversion with unchanged width
                    # Inout ports may undergo bit width changes, or partial inout->input / inout->output conversion
                    case origPort.direction
                    when :input
                      # Bit width change
                      if portBitWidth != origPortBitWidth then
                        vmodule.remove(origPort)
                        vmodule.add(port)
                        changeBitWidthPortList.push([port, lsbOffset, portBitWidth])
                      end
                      # Connection info for the moved-out instance port
                      connectNetList.push([port, dividedNet, origPortLsb])

                    when :output
                      # ModulePort generated from dividedNet has the split-side direction (opposite to this hierarchy)
                      # Split-side module is output, so this hierarchy is input
                      if newPort = dividedNet.getModulePort(vmodule.evalEnv, :output) then
                        newPort.changeDirection # Flip direction since this port belongs to the current hierarchy

                        newPortLsb = newPort.lsb(vmodule.evalEnv)
                        newPortBitWidth = newPort.bitWidth(vmodule.evalEnv)

                        if newPortBitWidth == origPortBitWidth then
                          # All bits change from output to input
                          # No renaming needed
                          origPort.changeDirection
                          changeDirectionPortList.push(origPort)
                        else
                          # Partial bits change from output to input; renaming required
                          # Assign the renamed input port via a continuous assignment

                          # New port (input side)
                          newPortName = generatePortName.call(port.name,newPortBitWidth,newPortLsb)
                          newPort.setName(newPortName)
                          vmodule.add(newPort)

                          # Internal connection
                          if newPort.bitWidth(vmodule.evalEnv) > 1 then
                            bitRange = newPort.bitRange
                          else
                            bitRange = newPort.bitRange.rightSide
                          end
                          assign = ContinuousAssignment.new(LhsVariable.new(port.name, LhsBitSelector.new(bitRange)),VariableReference.new(newPortName))
                          vmodule.add(assign)

                          # Rename external connection net
                          dividedNet.changeName(newPortName)

                          # New port info
                          addPortList.push(newPort)
                          # Connection info for the moved-out instance port
                          connectNetList.push([newPort, dividedNet, origPortLsb])
                        end

                      # ModulePort generated from dividedNet has the split-side direction (opposite to this hierarchy)
                      # Split-side module is input, so this hierarchy is output
                      elsif newPort = dividedNet.getModulePort(vmodule.evalEnv, :input) then
                        newPort.changeDirection # Flip direction since this port belongs to the current hierarchy

                        if newPortBitWidth != origPortBitWidth then
                          changeBitWidthPortList.push([port, lsbOffset, portBitWidth])
                        end
                        connectNetList.push([newPort, dividedNet, origPortLsb])

                      elsif portBitWidth != origPortBitWidth then
                        # Bit width change only (no new port)
                        vmodule.remove(origPort)
                        vmodule.add(port)
                        changeBitWidthPortList.push([port, lsbOffset, portBitWidth])
                        # Connection info for the moved-out instance port
                        connectNetList.push([port, dividedNet, origPortLsb])
                      end

                    when :inout
                      raise VerilogImplementationError.new("#{self.class}.moveInstanceOutside() cannot change inout port= #{vmodule.name}.#{origPort.name}")

                    end


                  else
                    #
                    # Create a new port and connect it to the new net
                    #
                    port = dividedNet.getModulePort(vmodule.evalEnv) # Port from the split net's perspective
                    port.changeDirection # Set opposite direction to the external port

                    lsb = port.lsb(vmodule.evalEnv)
                    bitWidth = port.bitWidth(vmodule.evalEnv)

                    if bitWidth == origVdec.bitWidth(vmodule.evalEnv) && lsb == origVdec.lsb(vmodule.evalEnv) then
                      # All bits are exposed externally, so replace net declaration with port
                      vmodule.remove(origVdec) 
                      vmodule.add(port)
                    else
                      # Only some bits are exposed externally, so rename via an assign statement
                      origPortName = port.name
                      newPortName = generatePortName.call(origPortName, bitWidth, lsb)
                      port.setName(newPortName)
                      vmodule.add(port)

                      if port.bitWidth(vmodule.evalEnv) > 1 then
                        bitRange = port.bitRange
                      else
                        bitRange = port.bitRange.rightSide
                      end

                      if port.direction == :input then
                        assign = ContinuousAssignment.new(LhsVariable.new(origPortName, LhsBitSelector.new(bitRange)), VariableReference.new(newPortName))
                      else
                        assign = ContinuousAssignment.new(LhsVariable.new(newPortName), VariableReference.new(origPortName, BitSelector.new(bitRange)))
                      end
                      vmodule.add(assign)
                      # Rename external connection
                      dividedNet.changeName(newPortName)
                    end

                    addPortList.push(port)
                    connectNetList.push([port, dividedNet, lsb])
                  end
                else
                  # 
                  # No connections remain in the current hierarchy
                  # 
                  if origVdec.is_a?(ModuleParameter) || origVdec.is_a?(Parameter) then
                    # Move parameter (stored in the same list as removed ports for now)
                    vmodule.remove(origVdec)
                    addParaList.push([vdec, dividedNet])
                    removePortList.push(origVdec)
                  elsif origPort then
                    # Move port from current hierarchy
                    vmodule.remove(origPort)
                    removePortList.push(origPort)
                    connectNetList.push([origPort, dividedNet, origPort.lsb(vmodule.evalEnv)])
                  else
                    # Remove net declaration from current hierarchy
                    vmodule.remove(origVdec)
                    connectNetList.push([nil, dividedNet, 0])
                  end
                end

            end
          end
        end
        # Remove the instance
        vmodule.remove(inst)

        # Re-link needed? moveInstanceOutside runs only once per hierarchy level, so it should be unnecessary
        #vmodule.link
        #vmodule.connect

        return inst, addPortList, changeDirectionPortList, changeBitWidthPortList, addParaList, connectNetList, removePortList
      else
        raise VerilogImplementationError.new("#{self.class}.moveInstanceOutside() wrong argument type = #{inst.class}")
      end
    end

    ## Move an instance up to the top module

    def moveInstanceHierarchically(vmodule, hierInst)
      if hierInst.targetInstance? then
        return vmodule.findInstanceByName(hierInst.first)
      else
        inst = vmodule.findInstanceByName(hierInst.first)
        if inst && submod = inst.moduleRef then
          # Recursively move from deeper hierarchy levels
          newinst = moveInstanceHierarchically(submod, hierInst.rest)

          # Move instance and nets out of the submodule
          (newinst, addPortList, changeDirectionPortList, changeBitWidthPortList, addParaList, connectNetList, removePortList) = moveInstanceOutside(submod, newinst)

          # Mark this module as modified
          setModify(vmodule)

          # Rename and add the moved instance

          name = "#{inst.name}_#{newinst.name}"
          i = 0
          while vmodule.findInstanceByName(name) do
            name = "#{inst.name}_#{newinst.name}_#{i}"
            i += 1
          end 
          newinst.setName(name)
          vmodule.add(newinst)

          # Generate a unique net name
          generateUniqNetName = lambda{|origName|
            name = origName
            i = 0
            while vmodule.findVariableByName(name) do
              name = "#{origName}_#{i}"
              i += 1
            end
            name
          }

          # Generate a unique net name and rename the connection
          createUniqNetName = lambda{|origConnection|
            if vmodule.findVariableByName(origConnection.name) then
              name = generateUniqNetName.call("#{inst.name}_#{origConnection.name}")
              origConnection.changeName(name)
            else
              name = origConnection.name
            end
            name
          }


          # Add bit selection
          addBitSelector = lambda{|vref, width, lsb|
            if vref.is_a?(VariableReference) then
              bitSelector = BitSelector.new
            elsif vref.is_a?(LhsVariable) then
              bitSelector = LhsBitSelector.new
            else
              raise VerilogImplementationError.new("moveInstanceHierarchically: internal error, addBitSelector.call(#{vref}, #{width},#{lsb})")
              # Convert the target instance port expression to a variable reference before running this
            end
            if width > 1 then
              msb = lsb + width - 1
              bitSelector.add(NumberConstant.new(msb, :integer))
              bitSelector.add(:":")
            end
            bitSelector.add(NumberConstant.new(lsb, :integer))
            vref.add(bitSelector)
            vref
          }

          # Replace non-variable port expression with an intermediate net
          replaceExpressionToVariable = lambda{|port|
            expr = port.expression
            if expr.is_a?(Expression) && !expr.is_a?(VariableReference) then
              name = generateUniqNetName.call("#{inst.name}_#{port.name}")
              vdec = Wire.new(name, BitRangeDefinition.new(NumberConstant.new(expr.bitWidth(vmodule.evalEnv)-1, :integer),:":", NumberConstant.new(0, :integer)))
              vmodule.add(vdec)
              vmodule.add(ContinuousAssignment.new(LhsVariable.new(name),expr))
              port.add(VariableReference.new(name))
            elsif expr.is_a?(LhsExpression) && !expr.is_a?(LhsVariable) then
              name = generateUniqNetName.call("#{inst.name}_#{port.name}")
              vdec = Wire.new(name, BitRangeDefinition.new(NumberConstant.new(expr.bitWidth(vmodule.evalEnv)-1, :integer),:":", NumberConstant.new(0, :integer)))
              vmodule.add(vdec)
              vmodule.add(ContinuousAssignment.new(expr,VariableReference.new(name)))
              port.add(LhsVariable.new(name))
            end
          }

          # Add new ports to the original instance
          addPortList.each {|modPort| inst.add(InstancePort.new(modPort))}

          # Ports with changed input/output direction
          #changeDirectionPortList

          # Connect nets on the instance port with the split nets (connected to the moved instance)
          connectNetList.each do |modPort, connection, origPortLsb|
            if modPort.is_a?(ModulePort) then

              if instPort = inst.findPortByName(modPort.name) then
                replaceExpressionToVariable.call(instPort) # Replace non-variable port expression with an intermediate net
              end

              origNet = instPort.expression

              if origNet.nil? then
                # Newly created port
                name = createUniqNetName.call(connection)
                instPort.add(VariableReference.new(name))
                vmodule.add(connection.declaration)

              elsif origNet.instance_of?(VariableReference) || origNet.instance_of?(LhsVariable) then
                # Existing port
                origNetLsb = origNet.lsb(vmodule.evalEnv)
                origNetBitWidth = origNet.bitWidth(vmodule.evalEnv)

                # vref.bitSelector origNet.bitSelector
                #    none               none            name only (same width)
                #    none               present         add origNet.bitSelector as-is (same width)
                #    present            none            convert and apply vref.bitSelector
                #    present            present         convert and apply vref.bitSelector
                connection.changeName(origNet.name)
                connection.connectList.each do |vref| 
                  unless vref.bitSelector then
                    addBitSelector.call(vref, origNetBitWidth, origNetLsb) if origNet.bitSelector
                  else
                    # vref has a bitSelector
                    vrefLsb = vref.lsb(inst.evalEnv)
                    vrefBitWidth = vref.bitWidth(inst.evalEnv)
                    # Convert vref.bitSelector relative to origNet.bitSelector
                    #
                    # origNetLsb = 1
                    # origPortLsb = 1
                    # vrefLsb = 2
                    #
                    #   origNet  Port   vref
                    # 5 
                    # 4 MSB      MSB
                    # 3                 MSB
                    # 2                 LSB
                    # 1 LSB      LSB
                    # 0 
                    lsb = vrefLsb - origPortLsb + origNetLsb
                    addBitSelector.call(vref, vrefBitWidth, lsb)
                  end
                end
              else
                raise VerilogImplementationError.new("moveInstanceHierarchically: connectNetList, internal error, #{vmodule.name}, inst=#{inst.name}, port=#{instPort}, connection=#{connection}")
              end
            end
          end

          # Ports with changed bit width (remaining ports on the original instance whose width changed)
          changeBitWidthPortList.each do |modPort, lsbOffset, portWidth|
            instPort = inst.findPortByName(modPort.name)
            replaceExpressionToVariable.call(instPort) # Replace non-variable port expression with an intermediate net
            expr = instPort.expression

            if expr.instance_of?(VariableReference) || expr.instance_of?(LhsVariable) then
              # Recompute bit selection relative to the variable's bit range
              exprLsb = expr.lsb(vmodule.evalEnv)
              lsb = exprLsb + lsbOffset
              addBitSelector.call(expr, portWidth, lsb)
            else 
              raise VerilogImplementationError.new("moveInstanceHierarchically(), changeBitWidthPortList, internal error: #{vmodule.name} #{name}(#{instPort})")
            end
          end


          # Move submodule parameters passed into the instance up to this module
          # If overridden at this hierarchy level, substitute the overridden value
          # Rename and add parameters
          addParaList.each do |paraDec, connection|
            if origInstParam = inst.findParameterByName(paraDec.name) then
              # Original instance already overrides the same parameter
              if newinstParam = newinst.findParameterByName(paraDec.name) then
                newinstParam.add(origInstParam.expression.dup)
              else
                newinst.add(origInstParam.dup)
              end
            else
              # Add as new parameter
              name = createUniqNetName.call(connection)
              paraDec.setName(name)
              vmodule.add(paraDec)
            end
          end


          # Remove obsolete ports and parameters
          removePortList.each do |modPort|
            if instPort = inst.findPortByName(modPort.name) then
              inst.remove(instPort)
            elsif instPort = inst.findParameterByName(modPort.name) then
              inst.remove(instPort)
            end
          end

          # Remove the module instance if its submodule becomes empty
          if submod.statementList.empty? then
            vmodule.remove(inst)
          end

          # Re-link needed? Required because an instance moved up from a lower hierarchy may be moved further up
          vmodule.link
          vmodule.connect

          return newinst
        end
      end
    end


    def refactor(hierarchicalInstanceList, newModuleName)
      # Convert strings to HierarchicalInstance objects
      instList = []
      hierarchicalInstanceList.each do |hierInst|
          if hierInst.is_a?(String) then
            instList.push(HierarchicalInstance.new(hierInst))
          elsif hierInst.is_a?(HierarchicalInstance) then
            instList.push(hierInst)
          else
            raise VerilogImplementationError.new("refactor(): wrong argument=#{hierInst}")
          end
      end

      # Move all target instances directly under the top module
      instList.each do |hierarchicalInstance|
        # Build entire hierarchy
        build_hierarchically(@topModule)
        # Expand generate blocks in modules along the hierarchical instance path
        expand_hierarchically(@topModule, hierarchicalInstance)
        # Rebuild after expansion to update module reference counts
        build_hierarchically(@topModule)
        # Uniquify any multiply-referenced module along the parent hierarchy path
        uniquify_hierarchically(@topModule, hierarchicalInstance.parent)
        # Rebuild after uniquify
        build_hierarchically(@topModule)

        # Tag target instance with group name (marking it for hierarchy refactoring)
        setInstanceGroup(hierarchicalInstance, newModuleName)
        # Build connectivity
        connect_hierarchically(@topModule)
        # Propagate group name to nets
        propergateGroup_hierarchically(@topModule)
        # Move instance to top module
        moveInstanceHierarchically(@topModule, hierarchicalInstance)
      end

      # Rebuild and update connectivity after moving instances
      build_hierarchically(@topModule)
      connect_hierarchically(@topModule)
      propergateGroup_hierarchically(@topModule)

      # Group all moved instances under top into a new submodule
      replaceGroupedItemsWithInstance(@topModule, newModuleName) unless @skipGenerateSubmodule

      # Clear group names
      clearGroup_hierarchically(@topModule)
    rescue Exception => e
      printError(e)
    end

  end
end
