# Copyright (c) 2017-2026 Junichiro Minamitani
# Supported by Verification Technology Inc.

module VRtlComposer
  class Obfuscation
    include LogMessage

    def initialize(moduleName)
      if moduleName.is_a?(String) then
        modName = moduleName
        unless moduleName = VerilogModule.find(modName) then
          raise VerilogImplementationError.new("#{self.class}.new() module not found: #{modName}")
        end
      elsif !moduleName.is_a?(VerilogModule) then
        raise VerilogImplementationError.new("#{self.class}.new() argument must be String or VerilogModule: #{moduleName}")
      end

      @topModule = moduleName
      @dont_touch_module_hash = {}
      @obfuscated_module_hash = {}
      @module_num = 1
    end

    def set_module_header(name)
      @module_name_header = name
    end

    def set_dont_touch(moduleName)
      if moduleName.is_a?(String) then
        @dont_touch_module_hash[moduleName] = true
      elsif moduleName.is_a?(Array) then
        moduleName.each {|modName| @dont_touch_module_hash[modName] = true}
      end
    end


    def obfuscate_module(vmod)
      if vmod.is_a?(String) then
        vmod = VerilogModule.find(vmod)
        return unless vmod
      end
      old_vmod_name = vmod.name

      if rename_hash = @obfuscated_module_hash[vmod.name] then
        VerilogModule.rename(vmod.name,rename_hash[:new_mod_name])
        port_name_hash = rename_hash[:port_name_hash]
        parameter_name_hash = rename_hash[:parameter_name_hash]
      else
        port_name_hash = nil
        parameter_name_hash = nil
      end

      vmod.link
      vmod.linkGeneratedInstance
      vmod.prepareFunctionConnection
      vmod.connect
      vmod.connectGenerateBlock
      vmod.connectFunctionBlock


      # Rename nets
      net_num = 0
      gen_new_net_name = lambda{"n#{net_num += 1}"}

      if var_list = vmod.findVariableByName(/.*/) then
        net_name_xref = {}

        var_list.each do |var|
          if port_name_hash && var.is_a?(PortDeclaration) then
            unless new_name = port_name_hash[var.name] then
              new_name = gen_new_net_name.call
            end
            net_name_xref[var.name] = new_name
            var.setName(new_name)
          elsif parameter_name_hash && var.is_a?(ModuleParameter) then
            unless new_name = parameter_name_hash[var.name] then
              new_name = gen_new_net_name.call
            end
            net_name_xref[var.name] = new_name
            var.setName(new_name)
          elsif var.is_a?(VariableDeclaration) then
            new_name = gen_new_net_name.call
            net_name_xref[var.name] = new_name
            var.setName(new_name)
          end
        end
        if net_list = vmod.findConnectionByName(/.*/) then
          net_list.each do |net|
            if net.declaration.is_a?(PortDeclaration) || net.declaration.is_a?(ModuleParameter) || net.declaration.is_a?(VariableDeclaration) then
              new_name = net.declaration.name
              if clist = net.connectList then
                clist.each {|vref| vref.setName(new_name)}
              end
            end
          end
          (@obfuscated_module_hash[old_vmod_name] ||= {})[:net_name_xref] = net_name_xref
        end
      end

      # Rename functions (declaration, return value variable, and calls)

      if func_hash = vmod.functionConnectionHash then
        func_hash.each do |func_name, func_connection|
          new_func_name = gen_new_net_name.call
          decl = func_connection[:declaration]
          return_value_connection = func_connection[:return_value_connection]
          function_call_list =  func_connection[:function_call_list]

          decl.setName(new_func_name)
          return_value_connection.connectList.each {|lhsVref| lhsVref.setName(new_func_name)}
          function_call_list.each{|fcall| fcall.setName(new_func_name)}
        end
      end

      # Collect instances
      inst_list = vmod.findInstanceByName(/.*/) || []

      # Collect instances inside generate blocks
      if vmod_statement_list = vmod.statementList then
        vmod_statement_list.each { |generate_block| 
          if generate_block.is_a?(GenerateBlock) then
            inst_list += generate_block.getInstanceList
          end
        }
      end

      # Rename instances
      inst_xref = {}
      inst_num = 1
      inst_list.each do |inst| 
        orig_name = inst.name
        new_name = "i#{inst_num}"
        inst.setName(new_name)
        inst_num += 1
        inst_xref[orig_name] = {:new_name => new_name, :old_module_name => inst.moduleName}
      end
      (@obfuscated_module_hash[old_vmod_name] ||= {})[:instance_name_xref] = inst_xref

      inst_list.each do |inst|
        modref = inst.moduleRef
        if new_name_hash = @obfuscated_module_hash[inst.moduleName] then
          # Already obfuscated module
          inst.setModuleName(new_name_hash[:new_mod_name])
          # Instance ports
          port_name_hash = new_name_hash[:port_name_hash]
          if port_name_hash && port_list = inst.portList then
            port_list.each do |instPort|
              old_port_name = instPort.name
              if new_port_name = port_name_hash[old_port_name] then
                instPort.setName(new_port_name)
              else
                # Unmapped port (not used in the previous instance)
                printError("Not change instance port: #{instPort.name} in #{old_vmod_name}")
              end
            end
          end
          # Instance parameters
          parameter_name_hash = new_name_hash[:parameter_name_hash]
          if parameter_name_hash && parameter_list = inst.parameterList then
            parameter_list.each do |instParameter|
              old_parameter_name = instParameter.name
              if new_parameter_name = parameter_name_hash[old_parameter_name] then
                instParameter.setName(new_parameter_name)
              elsif old_parameter_name
                # Unmapped parameter (not used in the previous instance)
                printError("Not changed instance parameter:'#{old_parameter_name}' in module '#{old_vmod_name}'")
              end
            end
          end
        elsif VerilogModule.find(inst.moduleName) && !@dont_touch_module_hash[inst.moduleName] then
          # Newly obfuscated module
          new_mod_name = "#{@module_name_header}#{@module_num}"
          @module_num += 1
          old_mod_name = inst.moduleName
          inst.setModuleName(new_mod_name)
          # Instance ports
          port_name_hash = {}
          if port_list = inst.portList then
            port_num = 1
            port_list.each do |instPort|
              old_port_name = instPort.name
              new_port_name = "p#{port_num}"
              instPort.setName(new_port_name)
              port_name_hash[old_port_name] = new_port_name
              port_num += 1
            end
          end
          # Instance parameters
          parameter_name_hash = {}
          if parameter_list = inst.parameterList then
            parameter_num = 1
            parameter_list.each do |instParameter|
              old_parameter_name = instParameter.name
              new_parameter_name = "q#{parameter_num}"
              instParameter.setName(new_parameter_name)
              parameter_name_hash[old_parameter_name] = new_parameter_name
              parameter_num += 1
            end
          end
          @obfuscated_module_hash[old_mod_name] ||= {}
          @obfuscated_module_hash[old_mod_name][:new_mod_name] = new_mod_name
          @obfuscated_module_hash[old_mod_name][:port_name_hash] = port_name_hash
          @obfuscated_module_hash[old_mod_name][:parameter_name_hash] = parameter_name_hash
          # Obfuscate inside the submodule
          obfuscate_module(old_mod_name)
        end
      end
    end

    @@run = false

    def self.run
      @@run
    end

    def execute
      @@run = true
      obfuscate_module(@topModule)
      @@run = false
    end

    def renameMap
      @obfuscated_module_hash
    end

    def newModuleNameList
      @obfuscated_module_hash.values.map{|e| e[:new_mod_name]}
    end

    def getRenamedInstancePath(hier_inst)
      hier_inst_list = hier_inst.split("/")
      renamed_inst_list = []
      old_mod_name = @topModule.name
      hier_inst_list.each do |find_inst|
        if old_mod_name_hash = @obfuscated_module_hash[old_mod_name] then
          if inst_hash = old_mod_name_hash[:instance_name_xref][find_inst] then
            renamed_inst_list.push(inst_hash[:new_name])
            old_mod_name = inst_hash[:old_module_name]
          elsif new_name = old_mod_name_hash[:net_name_xref][find_inst] then
            renamed_inst_list.push(new_name)
          else
            renamed_inst_list.push(find_inst)
          end
        else
          renamed_inst_list.push(find_inst)
        end
      end
      renamed_inst_list.join("/")
    end

  end
end
