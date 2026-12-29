# Copyright (c) 2017-2026 Junichiro Minamitani
# Supported by Verification Technology Inc.


module VRtlComposer
  module VerilogBodyItems
    include ProceduralVariableDeclaration


    def addWire(e)
      vmod = getParentVerilogModule
      if vmod && port = vmod.findPortByName(e.name) then
        # For legacy style, only add attributes to the port
        port.add(:wire)
        port.add(:signed) if e.signed
      else
        addStatement(e)
        addVariable(e)
      end
    end

    def removeWire(e)
      removeStatement(e)
      removeVariable(e)
    end

    @@treatAllParametersAsArgument = nil

    def addParameter(e)
      if @@treatAllParametersAsArgument then
        addModuleParameter(e)
      else
        addStatement(e)
        registerParameter(e)
      end
    end

    def removeParameter(e)
      if @@treatAllParametersAsArgument then
        removeModuleParameter(e)
      else
        removeStatement(e)
        removeVariable(e)
        #removeParameterValue(e.name)
      end
    end

    def addLocalParam(e)
      addStatement(e)
      registerParameter(e)
    end

    def removeLocalParam(e)
      removeStatement(e)
      removeVariable(e)
      #removeParameterValue(e.name)
    end

    def parameterList
      @parameterList
    end

    def registerParameter(e)
      addVariable(e)
      calcParameter(e)
    end

    def calcParameter(e)
      e.setParent(self)
      constant_expression = e.expression
      constant_expression = constant_expression.expression if constant_expression.is_a?(ExpressionInDeclaration)

      get_expression_list = lambda{|expr|
        #expr = expr.eval(evalEnv) if expr.is_a?(FunctionCall)  # TODO: Cannot support since function return values are integers only
        if expr.is_a?(VhdlMultipleValues) then
          expr.expressionList
        else
          printError("unsupported constant calculation: '#{vhdl(e)}'") # TODO: Should execution abort on error?
          return
        end
      }

      if e.recordType? then
        if expression_list = get_expression_list.call(constant_expression ) then
          record_type = findVhdlTypeByName(e.vhdlTypeName)
          if expand_name_list =  record_type.getRecordMemberList.map{|member| member.name} then
            expand_name_list.each_with_index do |member, i|
              setConstantValue("#{e.name}.#{member}", expression_list[i].eval(evalEnv).to_i)
            end
          end
        end
      elsif e.arrayType? then
        array_type =  findVhdlTypeByName(e.vhdlTypeName)
        if array_type.arrayDimension == 1 then
          if range = e.array.range(evalEnv) then
            array_size = e.array.bitWidth(evalEnv)
            if constant_expression.is_a?(VhdlMultipleValues) then
              value_array = constant_expression.generateArray(array_size, evalEnv)
              range.each do |index|
                setConstantValue("#{e.name}[#{index}]", value_array[index].eval(evalEnv).to_i)
              end
            else
              printError("unsupported constant calculation: '#{vhdl(e)}'") # TODO: Should execution abort on error?
            end
          else
            printError("cannot support array dimension > 1 : '#{vhdl(e)}'")
            return
          end
        elsif array_type.arrayDimension == 2 then
          range1 = e.array.range(evalEnv)
          range2 = e.array2.range(evalEnv)
          if constant_expression.is_a?(VhdlMultipleValues) then
            value_array = constant_expression.generateArray(array_size, evalEnv)
            range2.each do |index2|
              range1.each do |index1|
                setConstantValue("#{e.name}[#{index2}][#{index1}]", value_array[index2][index1].eval(evalEnv).to_i)
              end
            end
          else
            printError("unsupported constant calculation: '#{vhdl(e)}'") # TODO: Should execution abort on error?
          end
        else
          printError("cannot support array dimension > 2 : '#{vhdl(e)}'")
          return
        end
      elsif constant_expression.is_a?(VhdlMultipleValues) then
        setConstantValue(e.name, constant_expression.generateBitUnion.eval(evalEnv).to_i)
      elsif constant_expression
        setConstantValue(e.name, constant_expression.eval(evalEnv).to_i)
      else
        setConstantValue(e.name, 0) # TODO: Set zero when no expression is present
      end

    rescue VerilogNotConstantExpression => x
      printError("unsupported constant calculation: '#{e.name} = #{e.expression}' at line #{e.sourceLineNumber} in file '#{e.sourceFileName}")
    end

    def addGenvarDeclaration(e)
      addStatement(e)
      addVariable(e)
    end

    def removeGenvarDeclaration(e)
      removeStatement(e)
      removeVariable(e)
    end

    def addStatement(e)
      @statementList ||= []
      @statementList.push(e)
      e.setParent(self)
    end

    def removeStatement(e)
      @statementList.delete(e)
    end

    def statementList
      @statementList
    end

    def addInstanceHash(e)
      @instanceByName ||= {}
      @instanceByName[e.name] = e
    end

    def removeInstanceHash(e)
      @instanceByName.delete(e.name)
    end

    def addInstance(e)
      addInstanceHash(e)
      addStatement(e)
      # For VHDL, also add a component when an Instance is added
      get_vhdl_module = lambda {|vmod| 
        if vmod.is_a?(VerilogModule) then
          if vmod.file_type?(:vhdl) then
            vmod
          else
            nil
          end
        elsif vmod.is_a?(VerilogObject) && vmod.parent then
          get_vhdl_module(vmod.parent)
        else
          nil
        end
      }
      vhdl_module = get_vhdl_module.call(self)
      if vhdl_module.is_a?(VerilogModule) && (inst_module_ref = e.moduleRef) then
        vhdl_module.add(VhdlComponent.new(inst_module_ref))
      end
    end

    def removeInstance(e)
      removeInstanceHash(e)
      removeStatement(e)
    end

    def addDefparam(e)
      @defparamList ||= []
      @defparamList.push(e)
      addStatement(e)
    end

    def removeDefparam(e)
      @defparamList.delete(e)
      removeStatement(e)
    end

    def findInstanceByName(n, &getPattern)
      findObjectByPattern("findInstanceByName", @instanceByName, n, getPattern)
    end

    def findInstanceByModuleName(n, &getPattern)
      # Even for a single module name, multiple matches may exist, so convert to a Regexp for searching
      if n.is_a?(String) || n.is_a?(Symbol) then
        findObjectByPattern("findInstanceByModuleName", @instanceByName, Regexp.new("^#{n}$"), getPattern){|inst| inst.moduleName}
      elsif n.is_a?(VerilogObject) then
        findObjectByPattern("findInstanceByModuleName", @instanceByName, Regexp.new("^#{n.name}$"), getPattern){|inst| inst.moduleName}
      else
        findObjectByPattern("findInstanceByModuleName", @instanceByName, n, getPattern){|inst| inst.moduleName}
      end
    end

    def findInstanceByGroupName(n, &getPattern)
      findObjectByPattern("findInstanceByGroupName", @instanceByName, n, getPattern){|inst| inst.group}
    end

    def addContinuousAssignment(e)
      if e.name then
        @continuousAssignmentByName ||= {}
        unless old = @continuousAssignmentByName[e.name] then
          @continuousAssignmentByName[e.name] = e
        else
          printWarning("Multiple assignments: '#{e.name}' at line #{old.lhs.sourceLineNumber} and #{e.lhs.sourceLineNumber} in file #{e.lhs.sourceFileName}")
        end
      end
      addStatement(e)
    end

    def removeContinuousAssignment(e)
      @continuousAssignmentByName.delete(e.name)
      removeStatement(e)
    end

    def findContinuousAssignmentByName(n, &getPattern)
      findObjectByPattern("findContinuousAssignmentByName", @continuousAssignmentByName, n, getPattern)
    end

    def addBlock(e)
      if e.statement && e.statement.name then
        @blockByName ||= {}
        unless @blockByName[e.name] then
          @blockByName[e.name] = e
        else
          raise VerilogImplementationError.new("duplicated block name: #{e.name}")
        end
      end
      addStatement(e)
    end

    def removeBlock(e)
      @blockByName.delete(e.name) if e.name
      removeStatement(e)
    end

    def findBlockByName(n, &getPattern)
      findObjectByPattern("findBlockByName", @blockByName, n, getPattern)
    end

    def addAlwaysBlock(e)
      addBlock(e)
    end

    def removeAlwaysBlock(e)
      removeBlock(e)
    end

    def findAlwaysBlockByName(n, &getPattern)
      findBlockByName(n, getPattern)
    end

    def addInitialBlock(e)
      addBlock(e)
    end

    def removeInitialBlock(e)
      removeBlock(e)
    end

    def findInitialBlockByName(n, &getPattern)
      findBlockByName(n, getPattern)
    end


    def addFunctionBlock(e)
      @functionByName ||= {}
      if old = @functionByName[e.name] then
        unless self.is_a?(VhdlPackage) then
          printWarning("multiple function definition '#{e.name}' at #{e.sourceLineNumber} and #{old.sourceLineNumber} in file '#{e.sourceFileName}' ")
        end
      end
      @functionByName[e.name] = e
      addStatement(e)
      addVariable(e)
      e.setParent(self)
    end

    def removeFunctionBlock(e)
      @functionByName.delete(e.name)
      removeStatement(e)
    end

    def findFunctionByName(n, &getPattern)
      findObjectByPattern("findFunctionByName", @functionByName, n, getPattern)
    end

    def addTaskBlock(e)
      @taskByName ||= {}
      if old = @taskByName[e.name] then 
        unless self.is_a?(VhdlPackage) then
          printWarning("multiple task definition '#{e.name}' at #{e.sourceLineNumber} and #{old.sourceLineNumber} in file '#{e.sourceFileName}' ")
        end
      end
      @taskByName[e.name] = e
      addStatement(e)
      addVariable(e)
    end

    def removeTaskBlock(e)
      @taskByName.delete(e.name)
      removeStatement(e)
    end

    def findTaskByName(n, &getPattern)
      findObjectByPattern("findTaskByName", @taskByName, n, getPattern)
    end

    def addVhdlComponent(e)
      @componentList ||= []

      unless findComponentByName(e.name) then
        @componentList.push(e)
      end
      registerVhdlComponent(e)
    end

    def removeVhdlComponent(e)
      @componentList ||= []
      @componentList.delete(e)
      unregisterVhdlComponent(e)
    end

    def componentList
      @componentList
    end

    def registerVhdlComponent(e)
      @componentByName ||= {}
      @componentByName[e.name] = e
    end

    def unregisterVhdlComponent(e)
      @componentByName ||= {}
      @componentByName.delete(e.name)
    end

    def findComponentByName(n, &getPattern)
      @componentByName ||= {}
      findObjectByPattern("findComponentByName", @componentByName, n, getPattern)
    end

    ## Search only components defined within the architecture

    def findComponentWithinModule(n, &getPattern)
      comp = findComponentByName(n, &getPattern)
      if comp && @componentList && @componentList.include?(comp) then
        comp
      else
        nil
      end
    end

  # def deleteAllVhdlComponent
  #   @componentList = nil
  #   @componentByName = nil
  # end

    def addVhdlWithAssignment(e)
      addStatement(e)
    end

    def removeVhdlWithAssignment(e)
      removeStatement(e)
    end

    def addVhdlLibrary(e)
      @vhdlLibraryList ||= []
      @vhdlLibraryList.push(e)
    end

    def addVhdlUse(e)
      @vhdlLibraryList ||= []
      @vhdlLibraryList.push(e)
      import_package(e)
    end

    def vhdlLibraryList
      @vhdlLibraryList && @vhdlLibraryList.select{|obj| !(obj.is_a?(VhdlUse) && obj.getPackageName == "standard")} || []
    end

    def addStandardPackage
      add(VhdlUse.new("std", "standard", "all"))
    end

    def addIeeePackage(package_name)
      @vhdlLibraryList ||= []
      unless @vhdlLibraryList.index{|use| use.is_a?(VhdlUse) && use.getPackageName.casecmp?(package_name)} then
        index = @vhdlLibraryList.rindex{|use| use.is_a?(VhdlUse) && use.getLibraryName.casecmp?("ieee")}
        use_package = VhdlUse.new("IEEE", package_name, "all")
        @vhdlLibraryList.insert(index+1, use_package)
        import_package(use_package)
      else
      end
    end

    def import_package(e)
      @usedVhdlPackageList ||= []
      @vhdlPackageVariableList ||= []

      unless @usedVhdlPackageList.include?(e.getPackageName) then
        if package = VhdlPackage.find(e.getPackageName) then
          if type_list = package.builtInTypeList then
            type_list.each {|type| vhdl_defined_type.addType(type)}
          end

          if lib_list = package.vhdlLibraryList then
            lib_list.each do |statement|
              if statement.is_a?(VhdlUse) then
                import_package(statement)
              end
            end
          end
          if statement_list = package.statementList then
            statement_list.each do |statement|
              if statement.is_a?(Parameter) || statement.is_a?(VhdlConstant) then
                registerParameter(statement)
                @vhdlPackageVariableList.push(statement)
              elsif statement.is_a?(VariableDeclaration) then
                addVariable(statement)
                @vhdlPackageVariableList.push(statement)
              elsif statement.is_a?(FunctionBlock) then
                addVariable(statement)
              elsif statement.is_a?(TaskBlock) then
                addVariable(statement)
              elsif statement.is_a?(VhdlType) || statement.is_a?(VhdlSubtype) then
                vhdl_defined_type.addType(statement)
                if statement.enumType? then
                  addEnumConstant(statement)
                end
              elsif statement.is_a?(VhdlComponent) then
                # Register the component only; do not emit it to the RTL file.
                statement.setDefinedInPackage
                registerVhdlComponent(statement)
              elsif statement.is_a?(VhdlAttributeToolDirective) then
                # Do not add the attribute because adding it would emit it to the RTL file.
              elsif statement.is_a?(VhdlAttributeParameterDeclaration) then
                # Do not add the attribute because adding it would emit it to the RTL file.
              else
                raise VerilogImplementationError.new("#{self.class}.addVhdlUse does not support adding #{statement.class}")
              end
            end
          end
        else
          printError("package '#{e.getFullPackageName}' is not found, used in file '#{e.sourceFileName}'")
        end
        @usedVhdlPackageList << e.getPackageName
      end
    end

  end
end
