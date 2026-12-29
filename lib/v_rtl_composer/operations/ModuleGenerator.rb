# Copyright (c) 2017-2026 Junichiro Minamitani
# Supported by Verification Technology Inc.

module VRtlComposer
  class ModuleGenerator
    include LogMessage


    def generate(commandLine)
      @globalCommands ||= []
      if commandLine.is_a?(Array) && commandLine.length > 1 then
        modName = commandLine.first
        if modName.is_a?(Regexp) then
          # Store global commands
          @globalCommands.push(commandLine)
        elsif modName.is_a?(String) then
          topgen = TopGenerator.new(modName)
          printInfo "Generate module '#{modName}'......"

          topgen.set_skip_already_connected_ports(@skipAlreadyConnectedPorts)

          commandList = []

          # Global commands
          @globalCommands.each do |gcmd|
            if modName =~ gcmd.first then
              commandList += gcmd[1..-1]
            end
          end

          # Module generation commands
          commandList += commandLine[1..-1]

          linked = false
          commandList.each do |command|
            # Run link when a Connection command appears
            if command.first == Connection then
              if !linked then
                topgen.link
                linked = true
              end
            else
              if linked then
                linked = false
              end
            end

            # Generation command
            topgen.generate(command)
          end

          # Run link if not already linked
          topgen.link unless linked

          # Connect instance ports with matching names
          topgen.connect_same_name_instance_ports() unless @skipAutoInstancePortConnection

          # Connect open instance ports to module ports
          topgen.connect_open_instance_ports_to_module_ports() unless @skipAutoModulePortGereration

          # Auto-generate submodules
          topgen.generate_module()

          # Write generated submodules to files
          topgen.write_generated_module()

          # Check connectivity
          topgen.check_design()
        end
      else
        printError "command format error: #{commandLine}"
      end
    end

    def set_skip_already_connected_ports(f=true)
      @skipAlreadyConnectedPorts = f
    end

    def set_skip_auto_instance_port_connection(f=true)
      @skipAutoInstancePortConnection = f
    end

    def set_skip_auto_module_port_generation(f=true)
      @skipAutoModulePortGereration = f
    end
  end
end
