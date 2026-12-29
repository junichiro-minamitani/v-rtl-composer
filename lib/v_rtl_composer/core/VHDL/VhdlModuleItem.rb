# Copyright (c) 2017-2026 Junichiro Minamitani
# Supported by Verification Technology Inc.


module VRtlComposer
  class VhdlArchitectureName < VerilogObject
    def to_s
      @name
    end
    def to_vhdl
      to_s
    end
  end

  class VhdlComponent < VerilogObject

    def addModuleParameter(e)
      @genericList ||= []
      @genericList.push(e)
      @genericByName ||= {}
      @genericByName[e.name] = e
    end

    def parameterList
      @genericList
    end

    def findParameterByName(n, &getPattern)
      @genericByName ||= {}
      findObjectByPattern("findParameterByName", @genericByName, n, getPattern)
    end

    def addModulePort(e)
      @portList ||= []
      @portList.push(e)
      @portByName ||= {}
      @portByName[e.name] = e
    end

    def addVerilogModule(vmod)
      add(vmod.name)
      if para_list = vmod.parameterList then
        para_list.each {|para| add(para.dup)}
      end
      if port_list = vmod.portList then
        port_list.each {|port| add(port.dup)}
      end
    end

    def portList
      @portByName
    end

    def findPortByName(n, &getPattern)
      @portByName ||= {}
      findObjectByPattern("findPortByName", @portByName, n, getPattern)
    end

    def to_vhdl
      text = []
      text.push(tab("component #{@name} is"))
      incIndentLevel
      if @genericList && @genericList.length > 0 then
        text.push(tab("generic("))
        @genericList.each {|p| text.push(tab("#{vhdl(p)};"))}
        text.push(text.pop.sub(/;$/,""))
        text.push(tab(");"))
      end

      if @portList then
        text.push(tab("port("))
        @portList.each {|p| text.push(tab("#{vhdl(p)};"))}
        text.push(text.pop.sub(/;$/,""))
        text.push(tab(");"))
      end
      decIndentLevel
      text.push(tab("end component #{@name};"))
      return text
    end

    def to_vhdl_component
      to_vhdl
    end

    def link
      @moduleRef = VerilogModule.find(@name)
    end

    def nameCheck(type, thisList, entityList)
      if thisList && entityList then
        if thisList.length !=  entityList.length then
          printWarning("Number of #{type} are not equal between Component and Entity: #{@name}")
        end
        nameList = {}
        entityList.each {|orig| nameList[orig.name] = orig}

        thisList.each do|para|
          if !nameList[para.name] then
            printWarning("Component '#{@name}' #{type} '#{para.name}' is not defined in Entity description")
          elsif nameList[para.name] == :already_checked then
            printWarning("Component '#{@name}' #{type} '#{para.name}' is described twice")
          end
          nameList[para.name] = :already_checked
        end

        nameList.each do |key,value|
          if value != :already_checked then
            printWarning("Component '#{@name}' does not have #{type} '#{key}', but defined in Entity description")
          end
        end

      elsif thisList || entityList then
        printWarning("Component '#{@name}' #{type} description is different from Entity definition")
      end
    end

    @@entity_consistency_check = true

    def self.set_entity_consistency_check(v)
      @@entity_consistency_check = v
    end

    def check
      if @moduleRef then
        nameCheck('generic', @genericList, @moduleRef.parameterList)
        nameCheck('port',    @portList,    @moduleRef.portList)
      elsif @@entity_consistency_check
        puts "Component '#{@name}' description is not checked, because Entity definition is not found"
      end
    end

    def fileType
      :vhdl
    end

    def file_type? (*filetype_list)
      if filetype_list && !filetype_list.empty? then
        filetype_list.include?(:vhdl)
      else
        :vhdl
      end
    end

    def setDefinedInPackage
      @defined_in_package = true
    end

    def definedInPackage?
      @defined_in_package
    end
  end

  class VhdlModuleLibType < VerilogObject
    def addSymbol(e)
      @module_type = e
    end

    def entity?
      @module_type == :entity
    end

    def addIdentifier(e)
      @lib = e.value
    end

    def to_s
      to_vhdl
    end

    def to_vhdl
      case @module_type
      when :component
        "component "
      when :entity
        "entity #{@lib}."
      else
        ""
      end
    end
  end

  class VhdlConfigurationDeclaration < VerilogObject

    def addIdentifier(e)
      addString(e.value)
    end

    def addString(e)
      @nameList ||= []
      @nameList.push(e)
    end

    def addSymbol(e)
      @configType = e
    end

    def addInstanceParameter(e)
      @instanceParameterList ||= []
      @instanceParameterList.push(e)
      @instanceParameterByName ||= {}
      @instanceParameterByName[e.name] = e
      e.setParent(self)
    end

    def removeInstanceParameter(e)
      @instanceParameterList.delete(e)
      @instanceParameterByName.delete(e.name)
    end

    def parameterList
      @instanceParameterList
    end

    def addInstancePort(e)
      @instancePortList ||= []
      @instancePortList.push(e)
      @instancePortByName ||= {}
      @instancePortByName[e.name] = e
      e.setParent(self)
    end

    def removeInstancePort(e)
      @instancePortList.delete(e)
      @instancePortByName.delete(e.name)
    end

    def addInstancePortArray(array)
      array.each {|port| add(port)}
    end

    def portList
      @instancePortList
    end


    def to_vhdl
      text = []
      text.push(tab("configuration #{@nameList[0]} of #{@nameList[1]} is"))
      incIndentLevel
      text.push(tab("for #{@nameList[2]}"))

      if @configType then
        incIndentLevel
        text.push(tab("for #{@nameList[3]} : #{@nameList[4]}"))
        incIndentLevel
        text.push(tab("use #{@configType} #{@nameList[5]}.#{@nameList[6]}#{(@configType == :entity) ? '(' + @nameList[7] + ')' : ''}"))

        if @instanceParameterList && @instanceParameterList.length > 0 then
          incIndentLevel
          text.push(tab("generic map ("))
          incIndentLevel
          @instanceParameterList.each {|p| text.push(tab("#{vhdl(p)},"))}
          text.push(text.pop.sub(/,$/,""))
          decIndentLevel
          text.push(tab(")"))
          decIndentLevel
        end
        if @instancePortList && @instancePortList.length > 0 then
          incIndentLevel
          text.push(tab("port map ("))
          incIndentLevel
          @instancePortList.each {|p| text.push(tab("#{vhdl(p)},"))}
          text.push(text.pop.sub(/,$/,""))
          decIndentLevel
          text.push(tab(")"))
          decIndentLevel
        end
        text.push(tab(";"))

        decIndentLevel
        text.push(tab("end for;"))
        decIndentLevel
      end
      text.push(tab("end for;"))
      decIndentLevel
      text.push(tab("end configuration #{@nameList[0]};"))

      return text
    end
  end

  class VhdlConfigurationSpecification < VerilogObject

    def addIdentifier(e)
      addString(e.value)
    end

    def addString(e)
      @nameList ||= []
      @nameList.push(e)
    end

    def addSymbol(e)
      @configType = e
    end

    def addInstanceParameter(e)
      @instanceParameterList ||= []
      @instanceParameterList.push(e)
      @instanceParameterByName ||= {}
      @instanceParameterByName[e.name] = e
      e.setParent(self)
    end

    def removeInstanceParameter(e)
      @instanceParameterList.delete(e)
      @instanceParameterByName.delete(e.name)
    end

    def parameterList
      @instanceParameterList
    end

    def addInstancePort(e)
      @instancePortList ||= []
      @instancePortList.push(e)
      @instancePortByName ||= {}
      @instancePortByName[e.name] = e
      e.setParent(self)
    end

    def removeInstancePort(e)
      @instancePortList.delete(e)
      @instancePortByName.delete(e.name)
    end

    def addInstancePortArray(array)
      array.each {|port| add(port)}
    end

    def portList
      @instancePortList
    end


    def to_vhdl
      text = []
      text.push(tab("for #{@nameList[0]} : #{@nameList[1]}"))
      incIndentLevel
      text.push(tab("use #{@configType} #{@nameList[2]}.#{@nameList[3]}#{(@configType == :entity) ? '(' + @nameList[4] + ')' : ''}"))
      incIndentLevel

      if @instanceParameterList && @instanceParameterList.length > 0 then
        incIndentLevel
        text.push(tab("generic map ("))
        incIndentLevel
        @instanceParameterList.each {|p| text.push(tab("#{vhdl(p)},"))}
        text.push(text.pop.sub(/,$/,""))
        decIndentLevel
        text.push(tab(")"))
        decIndentLevel
      end
      if @instancePortList && @instancePortList.length > 0 then
        incIndentLevel
        text.push(tab("port map ("))
        incIndentLevel
        @instancePortList.each {|p| text.push(tab("#{vhdl(p)},"))}
        text.push(text.pop.sub(/,$/,""))
        decIndentLevel
        text.push(tab(")"))
        decIndentLevel
      end
      decIndentLevel
      decIndentLevel
      text.push(tab(";"))

      return text
    end
  end

  class VhdlToolDirective < VerilogObject
    def initialize(c)
      @context = c
    end

    def context
      @context
    end
  end

  class VhdlAttributeParameterDeclaration < VhdlToolDirective
    def addIdentifier(e)
      unless @name
        @name = e.value
      else
        @type = e.value
      end
    end

    def to_s
      to_vhdl
    end

    def to_vhdl
      tab("attribute\t#{@name}: #{@type};")
    end
  end

  class VhdlAttributeToolDirective < VhdlToolDirective
    def addIdentifier(e)
      unless @name
        @name = e.value
      else
        @objName = e.value
      end
    end

    def addSymbol(e)
      @type = e
    end

    def addExpression(e)
      @expression = e
    end

    def to_s
      to_vhdl
    end

    def to_vhdl
      tab("attribute\t#{@name} of #{@objName}: #{@type} is #{@expression};")
    end
  end

  class VhdlAssertStatement < VerilogObject
    def addExpression(e)
      @expression = e
    end

    def addVhdlReportStatement(e)
      @reportClause = e
    end

    def to_s
      to_vhdl
    end

    def to_vhdl
      tab("assert #{vhdl(@expression)} #{@reportClause.to_s}")
    end

    def eval(env)
      0
    end

    def expand(env)
      newobj = VhdlAssertStatement.new
      newobj.add(@expression.expand(env)) if @expression
      newobj.add(@reportClause.expand(env)) if @reportClause
      return [newobj]
    end

    def duplicate
      newobj = VhdlAssertStatement.new
      newobj.add(@expression.duplicate) if @expression
      newobj.add(@reportClause.duplicate) if @reportClause
      return newobj
    end


    def makeConnection(topmodule)
      @expression.makeConnection(topmodule) if @expression
    end

    def propergateGroup(group)
      @expression.propergateGroup(group) if @expression
    end

    def setParentAlwaysBlock(e)
    end

  end

  class VhdlReportStatement < VerilogObject
    def addExpression(e)
      @expression = e
    end

    def addSymbol(e)
      addString(e)
    end

    def addString(e)
      @option_list ||= []
      @option_list << e
    end

    def to_s
      "report #{vhdl(@expression)} #{@option_list && @option_list.join(' ')};"
    end

    def to_vhdl
      tab(to_s)
    end

    def eval(env)
      0
    end

    def expand(env)
      newobj = VhdlReportStatement.new
      newobj.add(@expression) if @expression
      @option_list.each {|opt| newobj.add(opt)} if @option_list
      return [newobj]
    end

    def duplicate
      newobj = VhdlReportStatement.new
      newobj.add(@expression.dupliate) if @expression
      @option_list.each {|opt| newobj.add(opt.dup)} if @option_list
      return newobj
    end

  end
end
