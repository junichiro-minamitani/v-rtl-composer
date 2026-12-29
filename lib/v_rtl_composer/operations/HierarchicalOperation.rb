# Copyright (c) 2017-2026 Junichiro Minamitani
# Supported by Verification Technology Inc.

module VRtlComposer
  class HierarchicalOperation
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
    end

    ## Module reference count

    def inc_referenceCount(moduleName)
      @moduleReferenceCount ||= {}
      if count = @moduleReferenceCount[moduleName] then
        @moduleReferenceCount[moduleName] = count + 1
      else
        @moduleReferenceCount[moduleName] = 1
      end
    end

    def referenceCount(moduleName)
      if @moduleReferenceCount then
        return @moduleReferenceCount[moduleName] 
      else
        raise VerilogImplementationError.new("#{self.class}: internal error, module is not found, referenceCount(#{moduleName})")
      end
    end

    def dec_referenceCount(moduleName)
      @moduleReferenceCount ||= {}
      if count = @moduleReferenceCount[moduleName] then
        if count > 0 then
          @moduleReferenceCount[moduleName] = count - 1
        else
          raise VerilogImplementationError.new("#{self.class}: internal error, reference count is negative, dec_referenceCount(#{moduleName})")
        end
      else
        raise VerilogImplementationError.new("#{self.class}: internal error, reference count is nil, dec_referenceCount(#{moduleName})")
      end
    end

    ## Run build hierarchically; execute before uniquify

    def build_hierarchically(mod=nil)
      mod ||= @topModule
      # Reset reference count when starting from top module
      if mod == @topModule then
        @moduleReferenceCount = nil
      end

      mod.build

      # Recursively process lower hierarchy
      if instList = mod.findInstanceByName(/.*/) then
        instList.each do |inst|
          submodName = inst.moduleName
          if submod = VerilogModule.find(submodName) then
            inc_referenceCount(submodName)
            inst.eachParameterValue{|para,value| submod.setConstantValue(para,value)} 
            build_hierarchically(submod)
          end
        end
      end
    end

    def build
      build_hierarchically(@topModule)
    end

    ## Expand generate blocks hierarchically (only for the specified hierarchical instance)

    def expand_hierarchically(vmodule, hierInstList, parentInst=nil)
      if hierInstList.is_a?(HierarchicalInstance) then
        parentInst.eachParameterValue{|para,value| vmodule.setConstantValue(para,value)} if parentInst
        vmodule.expandGenerateBlock
        unless hierInstList.empty? then
          instName = hierInstList.first
          inst = vmodule.findInstanceByName(instName) 
          if inst.is_a?(Instance) && inst.moduleRef then
             expand_hierarchically(inst.moduleRef, hierInstList.rest, inst)
          else
            raise VerilogImplementationError.new("#{self.class}.expand_hierarchically(): instance '#{instName}' not found at module '#{vmodule.name}'")
          end
        end
      else
        raise VerilogImplementationError.new("#{self.class}.expand_hierarchically(): wrong argument type: #{hierInstList.class} ")
      end
    end

    ## Expand generate blocks along the hierarchy specified by the hierarchy path

    def expand(hierInstList)
      if hierInstList.is_a?(String) then
        hierarchical_instance = HierarchicalInstance.new(hierInstList)
      elsif hierInstList.is_a?(HierarchicalInstance) then
        hierarchical_instance = hierInstList
      else
        raise VerilogImplementationError.new("#{__method__}: wrong argument=#{hierInstList}")
      end
      expand_hierarchically(@topModule, hierarchical_instance)
    end


    ## Duplicate a multiply-instantiated module and rename it
    ## Do nothing if already duplicated
    ## For RTL, duplicate the module if instantiated multiple times

    def uniquify_module(instance, currentScope, parentModule)
      currentModule = instance.moduleRef

      duplicate = false
      if !already_modify?(currentModule) then
        if currentModule.file_type?(:verilog) then
          if referenceCount(currentModule.name) > 1 then
            duplicate = true
          end
        elsif currentModule.file_type?(:vhdl) then
          if referenceCount(currentModule.name) > 1 || instance.component_declared_in_package? then
            duplicate = true
          end
        end
      end

      if duplicate then
        if m = currentModule.name.match(/^(\w+)_copy(\d+)$/) then
          orig_name = m[1]
          i = m[2].to_i + 1
        else
          orig_name = currentModule.name
          i = 1
        end
        begin
          newModuleName = "#{orig_name}_copy#{i}"
          i += 1
        end while VerilogModule.find(newModuleName)
        newModule = currentModule.uniquify(newModuleName)
        instance.setModuleRef(newModule)
        setModify(parentModule)
        setModify(newModule)
        inc_referenceCount(newModuleName)
        dec_referenceCount(currentModule.name)

        ((@duplicated_module_hash ||= {})[currentModule.name] ||= []).push(newModuleName)
        hier_inst = (currentScope+[instance.name]).join("/")
        (@changed_module_reference_hash ||= {})[hier_inst] = newModuleName
        setModifiedInstance(hier_inst)
        return newModule
      else
        return nil
      end
    end

    ## Run uniquify hierarchically (only for the specified hierarchical instance)

    def uniquify_hierarchically(vmodule, hierInstList, currentScope=[], parentInst=nil)
      if hierInstList.is_a?(HierarchicalInstance) then
        parentInst.eachParameterValue{|para,value| vmodule.setConstantValue(para,value)} if parentInst
        vmodule.expandGenerateBlock
        vmodule.build
        unless hierInstList.empty? then
          instName = hierInstList.first
          inst = vmodule.findInstanceByName(instName) 
          if inst.is_a?(Instance) && inst.moduleRef then
             uniquify_module(inst, currentScope, vmodule)
             uniquify_hierarchically(inst.moduleRef, hierInstList.rest, currentScope + [instName], inst)
          else
            raise VerilogImplementationError.new("#{self.class}.uniquify_hierarchically(): instance '#{instName}' not found at module '#{vmodule.name}'")
          end
        end
      else
        raise VerilogImplementationError.new("#{self.class}.uniquify_hierarchically(): wrong argument type: #{hierInstList.class} ")
      end
    end

    ## Run uniquify along the hierarchy specified by the hierarchy path

    def uniquify(hierInstList)
      if hierInstList.is_a?(String) then
        hierarchical_instance = HierarchicalInstance.new(hierInstList)
      elsif hierInstList.is_a?(HierarchicalInstance) then
        hierarchical_instance = hierInstList
      else
        raise VerilogImplementationError.new("#{__method__}: wrong argument=#{hierInstList}")
      end
      uniquify_hierarchically(@topModule, hierarchical_instance)
    end

    ## Hierarchical connection

    def connect_hierarchically(vmodule=nil)
      vmodule ||= @topModule
      if vmodule == @topModule then
        @check_flag = {}
      end
      unless @check_flag[vmodule.name] then
        @check_flag[vmodule.name] = true
        vmodule.connect
        if instList = vmodule.findInstanceByName(/.*/) then
          instList.each{|inst| connect_hierarchically(inst.moduleRef) if inst.moduleRef}
        end
      end
    end

    ## Propagate group names hierarchically

    def propergateGroup_hierarchically(mod=nil)
      mod ||= @topModule
      mod.propergateGroup

      # Recursively process lower hierarchy
      if instList = mod.findInstanceByName(/.*/) then
        instList.each do |inst|
          submodName = inst.moduleName
          if submod = VerilogModule.find(submodName) then
            propergateGroup_hierarchically(submod)
          end
        end
      end
    end

    ## Clear group names hierarchically

    def clearGroup_hierarchically(mod=nil)
      mod ||= @topModule
      mod.clearGroup

      # Recursively process lower hierarchy
      if instList = mod.findInstanceByName(/.*/) then
        instList.each do |inst|
          submodName = inst.moduleName
          if submod = VerilogModule.find(submodName) then
            clearGroup_hierarchically(submod)
          end
        end
      end
    end


    ## Hierarchical check

    def check_hierarchically(vmodule, hier_inst, instEvalEnv=nil)
      if vmodule == @topModule then
        @check_flag = {}
      end
      if !@check_flag[vmodule.name] || @check_all_instance then
        printInfo("")
        printInfo("Check #{hier_inst.join('/')} (#{vmodule.name}) ......")
        @check_flag[vmodule.name] = true
        instEvalEnv.eachConstantValue{|para,value| vmodule.setConstantValue(para,value)} if instEvalEnv
        vmodule.build
        vmodule.check_design
        if instList = vmodule.findInstanceByName(/.*/) then
          instList.each do|inst| 
            if submod = inst.moduleRef then
              check_hierarchically(submod, hier_inst + [inst.name], inst.evalEnv) 
            end
          end
        end
      end
    end

    ## Check all instances (the same module may be checked multiple times)

    def set_all_instance_check(v=true)
      @check_all_instance = v
    end

    ## Hierarchical connectivity check

    def check_design
      #build_hierarchically(@topModule)
      check_hierarchically(@topModule, [])

    rescue Exception => e
      printError(e)
    end

    ## Clear modified module list

    def clearModifyList()
      @modifiedModuleList = nil
    end

    ## Mark module as modified

    def setModify(vmodule)
      @modifiedModuleList ||= {}
      @modifiedModuleList[vmodule.name] = vmodule
    end

    ## Check whether a module has already been modified

    def already_modify?(vmodule)
      vmodule = vmodule.name if vmodule.is_a?(VerilogModule)
      if @modifiedModuleList then
        @modifiedModuleList[vmodule]
      else
        nil
      end
    end

    ## Get hash of modified modules

    def modified_module_hash
      @modifiedModuleList
    end

    ## Record a modified instance

    def setModifiedInstance(inst_name)
      (@modifiedInstanceList ||= []).push(inst_name)
    end

    ## Get list of modified instances

    def modified_instance_list
      (@modifiedInstanceList ||= []).uniq
    end

    ## Get hash of instances whose module reference was changed

    def changed_module_reference_hash
      @changed_module_reference_hash ||= {}
    end

    def duplicated_module_hash
      @duplicated_module_hash ||= {}
    end


    ## Write modified modules

    def write_update_module()
      if @modifiedModuleList then
        @modifiedModuleList.each do |modName, vmodule|
          RtlFile.write(vmodule) if vmodule
        end
      end
    end

  end
end
