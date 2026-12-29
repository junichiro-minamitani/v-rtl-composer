# Copyright (c) 2017-2026 Junichiro Minamitani
# Supported by Verification Technology Inc.


## Common module for searching variable declarations across hierarchies

module VRtlComposer
  module VariableAccess

    ## Retrieve variable declaration (hierarchy-aware)

    def getVariableDeclaration(env, name, no_error=false)
      currentScope = env.parent
      currentEnv = env

      # Repeat until variable declaration is found
      while !(vardef = currentEnv.findVariableByName(name)) do
        # Search enclosing parent scope
        while (currentScope = currentScope.parent) && !currentScope.is_a?(ProceduralVariableDeclaration) do end
        currentEnv = currentScope.evalEnv if currentScope

        unless currentScope && currentEnv then
          if no_error then
            return currentEnv,nil
          else
            raise VerilogImplementationError.new("variable '#{name}' is not declared #{env.parent && env.parent.sourceFileName}")
          end
        end
      end
      return currentEnv,vardef
    end

    ## Common routine

    def getVariableValue_common(env, name, check_constant_value, no_error)
      currentScope = env.parent
      currentEnv = env

      # Repeat until variable declaration is found
      while !(check_constant_value && (value = currentEnv.getConstantValueByName(name)) || (value = currentEnv.getGenvarValueByName(name))) do

        # Search enclosing parent scope
        while (currentScope = currentScope.parent) && !currentScope.is_a?(ProceduralVariableDeclaration) do end
        currentEnv = currentScope.evalEnv if currentScope

        unless currentScope && currentEnv then
          if no_error then
            return env,nil
          else
            raise VerilogNotConstantExpression.new("variable '#{to_s}' is not constant #{self.sourceFileName}")
          end
        end
      end
      return currentEnv,value
    end

    def setVariableValue_common(env, name, value, check_constant_value, force=false)
      currentScope = env.parent
      currentEnv = env
      oldConstantValue = nil
      oldGenvarValue = nil
      unless force then
        # Search for constant or variable declaration
        while !(check_constant_value && (oldConstantValue = currentEnv.getConstantValueByName(name)) || (oldGenvarValue = currentEnv.getGenvarValueByName(name)) || (varDecl = currentEnv.findVariableByName(name))) do

          # Search enclosing parent scope
          while (currentScope = currentScope.parent) && !currentScope.is_a?(ProceduralVariableDeclaration) do end
          currentEnv = currentScope.evalEnv if currentScope

          unless currentScope && currentEnv then
            raise VerilogNotConstantExpression.new("variable '#{to_s}' is not found #{env.parent && env.parent.sourceFileName}")
          end
        end
      end

      if force && currentEnv || oldConstantValue || oldGenvarValue || varDecl then
        if oldGenvarValue || varDecl.is_a?(GenvarDeclaration) then
          currentEnv.setGenvarValue(name, value)
        else
          currentEnv.setConstantValue(name, value)
        end
      else
        raise VerilogImplementationError.new("variable '#{name}' is not found #{env.parent && env.parent.sourceFileName}")
      end
    end

    ## Retrieve variable value (hierarchy-aware)

    def getVariableValue(env, name, no_error=false)
      getVariableValue_common(env, name, true, no_error)
    end

    ## Set variable value (record it in the environment of the hierarchy where the variable is declared)

    def setVariableValue(env, name, value, force=false)
      setVariableValue_common(env, name, value, true, force)
    end

    ## Retrieve genvar variable value (hierarchy-aware)
    def getGenvarValue(env, name, no_error=false)
      getVariableValue_common(env, name, false, no_error)
    end

    ## Set genvar variable value (record it in the environment of the hierarchy where the variable is declared)

    def setGenvarValue(env, name, value, force=false)
      setVariableValue_common(env, name, value, false, force)
    end


  end
end
