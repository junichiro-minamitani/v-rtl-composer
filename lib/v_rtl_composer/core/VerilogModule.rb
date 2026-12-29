# Copyright (c) 2017-2026 Junichiro Minamitani
# Supported by Verification Technology Inc.

module VRtlComposer
  class VerilogModule < VerilogObject

    include VerilogBodyItems

    def initialize(*items)
      super
      @vhdl_defined_type = VhdlDefinedType.create
      addStandardPackage
    end

    def vhdl_defined_type
      @vhdl_defined_type
    end

    def registerVhdlType(e)
      vhdl_defined_type.addType(e)
    end

    def findVhdlTypeByName(findPattern)
      @vhdl_defined_type && @vhdl_defined_type.findTypeByName(findPattern)
    end

    # Registration and lookup of VerilogModule objects

    ## Register in the Hash under the assigned name

    def addString(e)
      super
      @@moduleByName ||= {}
      unless previous = @@moduleByName[e] then
        @@moduleByName[e] = self
      else
        printWarning("module '#{e}' has already been loaded from #{previous.sourceFileName}")
      end
    end

    ## Remove previous name registration and re-register under the new name

    def setName(e)
      @@moduleByName ||= {}
      unless previous = @@moduleByName[e] then
        oldName = @name
        @@moduleByName.delete(@name)
        @@moduleByName[e] = self
      else
        raise VerilogImplementationError.new("[#{self.class}] module '#{e}' has already been loaded from #{previous.sourceFileName}")
      end
    end

    ## Find VerilogModule object(s) by String or Regexp
    ## String: returns a VerilogModule object
    ## Regexp: returns an Array of VerilogModule objects

    def self.findModuleByName(moduleFindPattern)
      @@moduleByName ||= {}
      if moduleFindPattern.is_a?(String) then
        @@moduleByName[moduleFindPattern]
      elsif moduleFindPattern.is_a?(Regexp) then
        result = []
        @@moduleByName.each do |moduleName, moduleObj|
          if moduleFindPattern =~ moduleName then
            result.push(moduleObj)
          end
        end
        return result
      else
        raise VerilogImplementationError.new("VerilogModule.findModuleByName() argument type must be String or Regexp: #{moduleFindPattern.class}")
      end
    end

    ## Find VerilogModule object(s) by String or Regexp
    ## String: returns a VerilogModule object
    ## Regexp: returns an Array of VerilogModule objects

    def self.find(s)
      VerilogModule.findModuleByName(s)
    end

    def self.delete(s)
      @@moduleByName ||= {}
      @@moduleByName.delete(s)
    end

    def self.deleteAllModules
      @@moduleByName = {}
    end

    def self.rename(s,d)
      if s.is_a?(String) && d.is_a?(String) then
        if m = VerilogModule.findModuleByName(s) then
          VerilogModule.delete(s)
          m.add(d)
        else
          raise VerilogImplementationError.new("#{self.class}.rename(#{s},#{d}) module '#{d}' not found")
        end
      else
        raise VerilogImplementationError.new("#{self.class}.rename(#{s},#{d}) argument type must be String")
      end
    end


    # Output variable declarations in the original input file order when writing files
    # Set to true when diffing against the original file
    # Recommended to be nil for auto-generation

    @@outputDeclarationInInputOrder = nil

    def self.setOutputDeclarationInInputOrder(v)
      @@outputDeclarationInInputOrder = v
    end

    # Distinguish between module parameter arguments and internal parameters
    # In Verilog-2001 style, or in legacy style, parameters appearing between
    # the port name list and port declarations (input/output/inout...) are
    # treated as module parameter arguments.
    # Any subsequent parameters are treated as internal parameters.

  #  @@treatAllParametersAsArgument = nil

    def self.setTreatAllParametersAsArgument(v)
      @@treatAllParametersAsArgument = v
    end

    # ---------------------------------------------------

    def addAttribute(e)
      (@attribute_list ||= []).push(e)
    end

    def attribute_list
      @attribute_list
    end

    def addPortDeclaration(e)
      addModulePort(ModulePort.new(e))
    end


    def addModulePort(e)
      @portByName ||= {}
      if p = @portByName[e.name] then
        if !p.direction then
          @portByName[e.name] = e
          if i = @portList.index(p) then
            @portList[i] = e
          else
            raise VerilogImplementationError.new("Internal error: module #{self.class.to_s}.addModluePort(#{e.to_s}) i=#{i}")
          end
        else
          raise VerilogImplementationError.new("Multiple port declaration: module #{self.name}: #{e.to_s}")
        end
      else
        @portByName ||= {}
        @portByName[e.name] = e
        @portList ||= []
        @portList.push(e)
      end
      addVariable(e)
      e.setParent(self)
    end

    def removeModulePort(e)
      @portByName.delete(e.name)
      @portList.delete(e)
    end

    def portList
      @portList
    end

    def findPortByName(n, &getPattern)
      findObjectByPattern("findPortByName", @portByName, n, getPattern)
    end

    def findInputPortByName(n, &getPattern)
      findObjectByPattern("findInputPortByName", @portByName, n, getPattern){|port| port.direction == :input && port.name}
    end

    def findOutputPortByName(n, &getPattern)
      findObjectByPattern("findOutputPortByName", @portByName, n, getPattern){|port| port.direction == :output && port.name}
    end

    def addModuleParameter(e)
      @parameterList ||= []
      @parameterList.push(e)
      registerParameter(e)
    end

    def removeModuleParameter(e)
      @parameterList.delete(e)
      removeVariable(e)
      #removeParameterValue(e.name)
    end

    def addGenerateBlock(e)
      addStatement(e)
      e.setParent(self)
    end

    def removeGenerateBlock(e)
      removeStatement(e)
    end

    def addVerilogModuleHeaderEnd(e)
      @header_end = true
    end

    def addVerilogEndModule(e)
      @endmodule = true
    end

    def endmodule?
      @endmodule
    end

    def addVerilogModule(vmod)
      if paralist = vmod.parameterList then
        paralist.each {|para| add(para)}
      end
      if portlist = vmod.portList then
        portlist.each {|port| add(port)}
      end
      if statmentlist = vmod.statementList then
        statmentlist.each {|statement| add(statement)}
      end
    end

    def addWireArray(array)
      array.each{|net| add(net)}
    end

    def addRegArray(array)
      array.each{|net| add(net)}
    end

    def addModulePortArray(array)
      array.each{|port| add(port)}
    end


    def to_s
      text = []
      if @attribute_list then
        @attribute_list.each{|a| text.push(tab(a))}
      end
      text.push(tab("module #{@name}"))
      incIndentLevel

      if @parameterList && @parameterList.length > 0 then
        text.push(tab("#("))
        incIndentLevel
        @parameterList.each {|p| text.push(tab("#{p},"))}
        text.push(text.pop.sub(/,$/,""))
        decIndentLevel
        text.push(tab(")"))
      end

      if @portList then
        text.push(tab("("))
        decIndentLevel
        text = joinLines(text,6) unless @attribute_list
        incIndentLevel
        incIndentLevel
        @portList.each {|p| text.push(tab("#{p},"))}
        decIndentLevel
        text.push(text.pop.sub(/,$/,""))
        text.push(tab(")"))
      end
      text.push(text.pop+";")

      decIndentLevel
      text = joinLines(text,5)
      incIndentLevel

      if @statementList then
        if @@outputDeclarationInInputOrder then
          # Output variable declarations in input order
          text += verilogStatementToStringArray(@statementList)
        else
          # Output variable declarations first (including function declarations)
          reorderedVariableList = []
          reorderedStatementList = []
          @statementList.each do |statement|
            if statement.is_a?(VariableDeclaration) || statement.is_a?(FunctionBlock) then
              reorderedVariableList.push(statement) unless findPortByName(statement.name)
            else
              reorderedStatementList.push(statement)
            end
          end
          text += verilogStatementToStringArray(reorderedVariableList)
          text += verilogStatementToStringArray(reorderedStatementList)
        end
      end

      decIndentLevel
      text.push(tab("endmodule"))
      return text
    end


    ## Link Instance port info and parameter arguments with VerilogModule definitions

    def link

      if @componentList then
        @componentList.each {|comp| comp.link}
      end
      @defparamByInstName = {}
      if @defparamList then
        @defparamList.each do |defparam|
          if defparam.hierarchyDepth == 1 then
            instName = defparam.instanceName
            paraHash = @defparamByInstName[instName] || {}
            paraHash[defparam.parameterName] = defparam.expression.eval(evalEnv)
            @defparamByInstName[instName] = paraHash
          else
            printError "module '#{@name}' defparam's hierarchy depth exceeds 1: #{defparam}"
          end
        end
      end

      if @statementList then
        @statementList.each do |statement| 
          if statement.is_a?(Instance) then
            statement.link
          elsif statement.is_a?(GenerateBlock) then
            statement.link
          end
        end
      end
    end

    def defparamByInstName(instName)
      @defparamByInstName[instName]
    end

    ## Evaluate generate statements

    def evalGenerateBlock
      if @generatedList then
        # Remove previously generated variables and instances
        @generatedList.each do |statement|
          removeGeneratedStatement(statement)
        end
      end
      @generatedList = []
      if @statementList then
        @statementList.each do |statement| 
          if statement.is_a?(GenerateBlock)
            @generatedList += statement.expand
          end
        end
      end
      # Register generated variables and link instances
      @generatedList.each do |statement|
        updateGeneratedStatement(statement)
      end
    end

    def generatedList
      @generatedList
    end

    ## Expand generate statements

    def expandGenerateBlock
      # Clear previously generated items if present
      if @generatedList then
        # Remove previously generated variables and instances
        @generatedList.each do |statement|
          removeGeneratedStatement(statement)
        end
      end
      @generatedList = nil

      link

      if @statementList then
        # Record objects to be generated
        newStatementList = []
        generated = false

        @statementList.each do |statement| 
          if statement.is_a?(GenerateBlock)
            # Keep only the expanded contents of the generate block
            expandedList = statement.expand
            expandedList.each do |statement| 
              newStatementList.push(statement)
              # Update only the added items
              updateGeneratedStatement(statement)
            end
            generated = true
          elsif statement.is_a?(GenvarDeclaration) then
            # Do not retain genvar declarations as they are removed
          else
            newStatementList.push(statement)
          end
        end

        if generated then
          # Remove all existing statements
          @statementList.dup.each {|statement| remove(statement)}
          # Add the replacement statements
          newStatementList.dup.each {|statement| add(statement)}
        end
      end
    end

    ## Register generated variables and instances

    def updateGeneratedStatement(statement)
      if statement.is_a?(Parameter) then
          registerParameter(statement)
      elsif statement.is_a?(VariableDeclaration) then
          statement.setParent(self)
          addVariable(statement)
      elsif statement.is_a?(Instance) then
          statement.setParent(self)
          addInstanceHash(statement)
          statement.link
      end
    end

    ## Remove generated variables and instances

    def removeGeneratedStatement(statement)
      if statement.is_a?(VariableDeclaration) then
          removeVariable(statement)
      elsif statement.is_a?(Instance) then
          removeInstanceHash(statement)
      end
    end

    ## Link instances inside generate blocks

    def linkGeneratedInstance
      if @statementList then
        inst_list = []
        @statementList.each do |statement| 
          if statement.is_a?(GenerateBlock) then
            inst_list += statement.getInstanceList
          end
        end
        inst_list.each do |inst|
          inst.link
        end
      end
    end


    def build
      link
      evalGenerateBlock
    end

    def addConnection(net)
      @netByName ||= {}
      @netList ||= []

      old = @netByName[net.name]

      if !old then
        @netByName[net.name] = net
        @netList.push(net)
      elsif old.declaration.is_a?(PortDeclaration) && net.declaration.is_a?(VariableDeclaration) then
        old.add(net)
      elsif file_type?(:verilog, :vhdl) then
        printWarning("Multiple declaration: #{net.name} at line #{old.declaration.sourceLineNumber} and #{net.declaration.sourceLineNumber} in file #{sourceFileName}")
      else
        printWarning("Multiple declaration: #{net.name} in module '#{name}' : file #{sourceFileName}")
      end
      net.setParent(self)
    end

    def netList
      @netList
    end

    def findConnectionByName(n, &getPattern)
      findObjectByPattern("findConnectionByName", @netByName, n, getPattern)
    end

    ## Generate connectivity information

    def connect
      @netByName = nil
      @netList = nil

      # Create Connection objects
      if @portList then
        @portList.each {|p| add(Connection.new(p))}
      end

      if @parameterList then
        @parameterList.each {|p| add(Connection.new(p))}
      end

  #    if vlist = findVariableByName(/.*/) then
  #      vlist.each do |vdecl|
  #        if vdecl.is_a?(VariableDeclaration) && !vdecl.is_a?(GenvarDeclaration) then
  #          if vdecl.arrayType? then
  #            vdecl.expandNameList(evalEnv).each do |netName| 
  #              net = Connection.new(vdecl)
  #              net.add(netName) # Overwrite name
  #              add(net)
  #            end
  #          else
  #            add(Connection.new(vdecl))
  #          end
  #        end
  #      end
  #    end

      for list in [@statementList, @generatedList] do
  #   for list in [@generatedList] do
        if list then
          list.each do |declaration|
            if declaration.is_a?(VariableDeclaration) && !declaration.is_a?(GenvarDeclaration) then
              if declaration.array then
                declaration.expandNameList(evalEnv).each do |netName| 
                  net = Connection.new(declaration)
                  net.add(netName) # Overwrite name
                  add(net)
                end
              else
                add(Connection.new(declaration))
              end
            end
          end
        end
      end

      # Register variables/constants defined in VHDL packages
      if @vhdlPackageVariableList then
        @vhdlPackageVariableList.each do |declaration|
          if declaration.is_a?(VariableDeclaration) && !declaration.is_a?(GenvarDeclaration) then
            if declaration.array then
              declaration.expandNameList(evalEnv).each do |netName| 
                net = Connection.new(declaration)
                net.add(netName) # Overwrite name
                add(net)
              end
            else
              add(Connection.new(declaration))
            end
          end
        end
      end

      # Connect Connection objects
      if @portList then
        @portList.each {|p| p.makeConnection(self)}
      end

      for list in [@statementList, @generatedList] do
        if list then
          list.each do |statement| 
            if statement.is_a?(AlwaysBlock) || statement.is_a?(InitialBlock) then
              statement.setParentAlwaysBlock
            end
            if statement.is_a?(Instance) || statement.is_a?(ContinuousAssignment) || statement.is_a?(AlwaysBlock) || statement.is_a?(VariableDeclaration) || statement.is_a?(InitialBlock) then
              statement.makeConnection(self)
            end
          end
        end
      end

    end

    def connectGenerateBlock
      if @statementList then
        @statementList.each do |declaration|
          if declaration.is_a?(GenvarDeclaration) then
            if declaration.array then
              declaration.expandNameList(evalEnv).each do |netName| 
                net = Connection.new(declaration)
                net.add(netName) # Overwrite name
                add(net)
              end
            else
              add(Connection.new(declaration))
            end
          end
        end
        @statementList.each do |statement|
          if statement.is_a?(GenerateBlock) then
            statement.makeConnection(self)
          end
        end
      end
    end

    def prepareFunctionConnection
      if func_list = findFunctionByName(/.*/) then
        func_list.each do |decl| 
          (@function_connection_hash ||= {})[decl.name] = {:declaration => decl, :return_value_connection => nil, :function_call_list => []}
        end
      end
    end

    def functionConnectionHash
      @function_connection_hash
    end

    def connectFunctionCall(funcall)
      if @function_connection_hash && @function_connection_hash[funcall.name] then
        @function_connection_hash[funcall.name][:function_call_list].push(funcall)
      end
    end

    def connectFunctionBlock
      if @statementList then
        @statementList.each do |func_block|
          if func_block.is_a?(FunctionBlock) then
            return_value_connection = Connection.new(func_block.name)
            @function_connection_hash[func_block.name][:return_value_connection] = return_value_connection
            addConnection(return_value_connection)
  #         addVariable(func_block)
            func_block.makeConnection(self)
          end
        end
      end
    end

    ## Connectivity check

    def check
      if @componentList then
        @componentList.each {|comp| comp.check}
      end

      if @portList then
        @portList.each {|port| port.check}
      end

      if !@port_only && (@statementList.is_a?(Array) && @statementList.length > 0 || @generatedList.is_a?(Array) && @generatedList.length > 0) then
        for list in [@statementList, @generatedList] do
          if list then
            list.each do |statement| 
              if statement.is_a?(Instance)  then
                statement.check
              end
            end
          end
        end

        if @netList then
          @netList.each {|net| net.check(evalEnv)}
        end
      else
        printWarning "module '#{@name}' body description missing (port only)"
      end
    end

    def check_design
      connect
      check
    end

    def setPortOnly(v)
      @port_only = v
    end

    def portOnly?
      @port_only
    end

    ## Propagate group name to connections for identification

    def propergateGroup
      if @statementList then
        @statementList.each do |statement| 
          if statement.is_a?(Groupable) && groupName = statement.group then
            statement.propergateGroup(groupName)
          end
        end
      end
    end

    ## Clear group names from instances and connections

    def clearGroup
      if @statementList then
        @statementList.each do |statement| 
          if statement.is_a?(Groupable) && statement.group then
            statement.setGroup(nil)
            statement.propergateGroup(nil)
          end
        end
      end
    end


    ## Return instances corresponding to each group as a Hash.
    ## key = group name
    ## value = Array<instance>

    def findInstanceByGroup(groupNamePattern=/.*/)

      if groupNamePattern.is_a?(String) then
        groupNamePattern = Regexp.new("^#{groupNamePattern}$")
      end
      unless groupNamePattern.is_a?(Regexp) then
        raise VerilogImplementationError.new("VerilogModule.findInstanceByGroup() wrong argument type = #{groupNamePattern.class}")
      end

      instByGroup = {}

      if @statementList then
        @statementList.each do |statement| 
          if statement.is_a?(Groupable) then
            groupName = statement.group
            if groupNamePattern =~ groupName then
              instList = (instByGroup[groupName] || [])
              instList.push(statement)
              instByGroup[groupName] = instList
            end
          end
        end
      end

      return instByGroup
    end

    ## Remove instances corresponding to each group and return them as a Hash.
    ## key = group name
    ## value = Array<instance>

    def removeInstanceByGroup(groupNamePattern=/.*/)
      instHash = findInstanceByGroup(groupNamePattern)
      instHash.each {|groupName, instance| remove(instance)}
      return instHash
    end


    ## Keep port declarations and remove internal body statements

    def removeAllContent
      contentList = @statementList
      contentList.each {|content| remove(content)}
    end


    ## Copy VerilogModule object

    ## When copying and renaming a VerilogModule object, Marshal deep-copy consumes excessive memory,
    ## so perform only the minimal required copy instead.
    ##          Variables to consider for copying:
    ##              From VerilogObject:
    ##                  @name ... not needed
    ##          *       @parent ... not needed? Needs update if parent is copied
    ##                  @sourceFileName .. not needed
    ##                  @sourceLineNumber .. not needed
    ##              From VerilogBodyItems:
    ##                  From ProceduralVariableDeclaration:
    ##          *           @evalEnv ... copy required
    ##                          @variableByName
    ##                          @constantExpressionByName
    ##                      @overwriteParameterHash ... not needed
    ##          *       @statementList .... required
    ##          *       @instanceByName ... not needed directly, but needs update if children are copied
    ##                  @defparamList ... not needed
    ##          *       @continuousAssignmentByName ... required
    ##                  @blockByName ... not needed
    ##                  @functionByName... not needed
    ##                  @taskByName ... not needed
    ##              From LogMessage ... not needed
    ##          *   @portByName ... required because ports are added
    ##          *   @portList ... required because ports are added
    ##              @parameterList ... not needed
    ##          *   @evalEnv 
    ##          *   @statementList ... required because assignments are added
    ##              @defparamByInstName ... not needed
    ##              @generatedList .. not needed
    ##              @netByName ... not needed
    ##              @netList ... not needed
    ##
    ##              @vhdlPackageVariableList ... not needed
    ##              @usedVhdlPackageList ... not needed
    ##              @vhdlLibraryList ... not needed
    ##              @componentList ... component names change, auto-generated on VHDL output so nil is fine
    ##              @componentByName .. nil
    ##              @fileType ... not needed

    def copy_for_uniquify
      @vhdl_defined_type = VhdlDefinedType.create
      addStandardPackage

      @evalEnv = nil

      if old_vhdl_lib_list = @vhdlLibraryList then
        @vhdlLibraryList = nil
        @vhdlPackageVariableList = nil
        @usedVhdlPackageList = nil
        old_vhdl_lib_list.each{|lib| add(lib.dup)}
      end

      if old_para_list = @parameterList then
        @parameterList = nil
        old_para_list.each{|para| add(para.dup)}
      end

      if old_port_list = @portList then
        @portByName = nil
        @portList = nil
        old_port_list.each{|port| add(port.dup)}
      end

      # Not actually used, so duplication is not supported
      # @vhdlEntityAttributeList
      # @vhdlArchitectureAttributeList

      if old_comp_list = @componentList then
        @componentList = nil
        @componentByName = nil
        old_comp_list.each{|comp| add(comp.dup)}
      end

      if old_statement_list = @statementList then
        @statementList =nil
        @continuousAssignmentByName = nil
        @instanceByName = nil
        @blockByName = nil
        @functionByName = nil
        @taskByName = nil
        @generatedList = nil
        old_statement_list.each {|statement| add(statement.duplicate)}
      end

      if old_defparam_list = @defparamByInstName then
        @defparamByInstName = nil
        old_defparam_list.each{|dp| add(dp.dup)}
      end

      # @vhdlConfigurationDeclarList
      # @vhdlConfigurationSpecList
    end

    def uniquify(newModuleName)
      if newModuleName.is_a?(String) then
        unless VerilogModule.find(newModuleName) then
          newModule = self.dup
          newModule.copy_for_uniquify
          newModule.add(newModuleName) # Register under the new name via add
          return newModule
        else
          raise VerilogImplementationError.new("VerilogModule.uniquify(#{newModuleName}) module name is already defined")
        end
      else
        raise VerilogImplementationError.new("VerilogModule.uniquify(#{newModuleName}) argument must be String")
      end
    end

    # multiple file formats support

    def setSystemCMode
      @fileType = :systemC
    end

    def setVhdlMode
      @fileType = :vhdl
    end

    def setVerilogMode
      @fileType = :verilog
    end

    def fileType
      @fileType
    end

    def file_type? (*filetype_list)
      if filetype_list && !filetype_list.empty? then
        filetype_list.include?(@fileType)
      else
        @fileType
      end
    end

    def fileNameExtension
      case @fileType
      when :systemC
        ".sc"
      when :vhdl
        ".vhd"
      when :verilog
        ".v"
      else
        ""
      end
    end

    # VHDL 


    def addVhdlArchitectureName(e)
      @architectureName = e
    end


    def vhdlPortList
      text = []
      if @parameterList && @parameterList.length > 0 then
        text.push(tab("generic("))
        @parameterList.each {|p| text.push(tab("#{vhdl(p)};"))}
        text.push(text.pop.sub(/;$/,""))
        text.push(tab(");"))
      end

      if @portList then
        text.push(tab("port("))
        port_hash = {}
        @portList.each {|p| port_hash[p.name] = p}
        port_hash.each_value{|p| text.push(tab("#{vhdl(p)};"))}
        text.push(text.pop.sub(/;$/,""))
        text.push(tab(");"))
      end
      return text
    end

    def addVhdlConfigurationDeclaration(e)
      @vhdlConfigurationDeclarList ||= []
      @vhdlConfigurationDeclarList.push(e)
    end

    def addVhdlConfigurationSpecification(e)
      @vhdlConfigurationSpecList ||= []
      @vhdlConfigurationSpecList.push(e)
    end

    def addVhdlAttributeParameterDeclaration(e)
      if e.context == :entity then
        @vhdlEntityAttributeList ||= []
        @vhdlEntityAttributeList.push(e)
      else
        @vhdlArchitectureAttributeList ||= []
        @vhdlArchitectureAttributeList.push(e)
      end
    end

    def addVhdlAttributeToolDirective(e)
      if e.context == :entity then
        @vhdlEntityAttributeList ||= []
        @vhdlEntityAttributeList.push(e)
      else
        @vhdlArchitectureAttributeList ||= []
        @vhdlArchitectureAttributeList.push(e)
      end
    end


    def to_vhdl

      text = []

      # library section

      if vhdlLibraryList then
        vhdlLibraryList.each{|s| text.push(tab(s.to_vhdl))}
      else
        text.push(tab("library IEEE;"))
        text.push(tab("use IEEE.std_logic_1164.all;"))
      end
      text.push(tab(""))

      # entity section

      text.push(tab("entity #{@name} is"))
      incIndentLevel

      text += vhdlPortList

      # Attributes within entity

      if @vhdlEntityAttributeList then
        @vhdlEntityAttributeList.each do|s|
          text << s.to_vhdl
        end
      end

      decIndentLevel
      text.push(tab("end entity #{@name};"))

      # architecture section

      if @statementList then
        text.push(tab(""))

        text.push(tab("architecture #{@architectureName || 'RTL'} of #{@name} is"))
        incIndentLevel

        if @@outputDeclarationInInputOrder then
          # Output variable declarations in input order
          text += verilogStatementToStringArray(@statementList)
        else
          # Output variable declarations first
          reorderedDeclarationList = []
          reorderedStatementList = []

          reorderedComponentList = []
          # Component declarations
          if @componentList then
            @componentList.each do |comp|
              inst_list = findInstanceByModuleName(comp)
              unless inst_list.empty? then
                inst = inst_list[0]
                if port_list = inst.findPortByName(/.*/) then
                  port_list.each do |port|
                    unless comp.findPortByName(port.name) then
                      if inst && inst.moduleRef && modport = inst.moduleRef.findPortByName(port.name) then
                        comp.add(modport)
                      end
                    end
                  end
                end
                reorderedComponentList.push(comp)
              end
            end
          end

          # Body

          @statementList.each do |statement|
            if statement.is_a?(VariableDeclaration) || statement.is_a?(VhdlType) || statement.is_a?(VhdlSubtype)  || statement.is_a?(FunctionBlock) || statement.is_a?(TaskBlock) then
              reorderedDeclarationList.push(statement)
            elsif statement.is_a?(Instance) then
              refMod = statement.moduleRef
              if refMod.is_a?(VerilogModule) && !findComponentByName(refMod.name) && !statement.entity? then
                reorderedComponentList.push(refMod)
                addVhdlComponent(refMod)
              end
              reorderedStatementList.push(statement)
            else
              reorderedStatementList.push(statement)
            end
          end

          # Signal/variable/type/function declarations

          text += vhdlStatementToStringArray(reorderedDeclarationList)
          text.push(tab(""))

          # Component declarations

          reorderedComponentList.each do |refMod|
            text += refMod.to_vhdl_component
            text.push("")
          end

          # Attributes within architecture

          if @vhdlArchitectureAttributeList then
            @vhdlArchitectureAttributeList.each do|s|
              text << s.to_vhdl
            end
            text.push(tab(""))
          end

          # configuration specification 

          if @vhdlConfigurationSpecList then
            @vhdlConfigurationSpecList.each do |s|
                text.push(s.to_vhdl)
            end
            text.push("")
          end

          # Architecture body

          decIndentLevel
          text.push(tab("begin"))
          incIndentLevel
          text += vhdlStatementToStringArray(reorderedStatementList)
          decIndentLevel
        end

        text.push(tab("end architecture #{@architectureName || 'RTL'};"))
      end

      # configuration declaration 

      if @vhdlConfigurationDeclarList then
        @vhdlConfigurationDeclarList.each do |s|
            text.push("")
            text.push(s.to_vhdl)
        end
      end


      return text
    end


    def to_vhdl_component
      text = []
      text.push(tab("component #{@name} is"))
      incIndentLevel

      text += vhdlPortList

      decIndentLevel
      text.push(tab("end component #{@name};"))
      text.push(tab(""))
      return text
    end

  end

  class VerilogModuleHeaderEnd < VerilogObject
  end

  class VerilogEndModuleH < VerilogObject
  end
end
