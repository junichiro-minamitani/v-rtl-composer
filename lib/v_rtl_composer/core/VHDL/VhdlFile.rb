# Copyright (c) 2017-2026 Junichiro Minamitani
# Supported by Verification Technology Inc.

module VRtlComposer
  class VhdlFile

    def self.set_read_directory_path(dlist=nil)
      push_dir = lambda do |d|
        if d.is_a?(String) then
          d = "#{d}/" unless d =~ /\/$/
          @@read_directory_path.push(d)
        end
      end

      if dlist.is_a?(Array) then
        @@read_directory_path = [""]
        dlist.each {|dir| push_dir.call(dir)}
      elsif dlist.is_a?(String) then
        @@read_directory_path = [""]
        push_dir.call(dlist)
      else
        raise VhdlImplementationError.new("VhdlFile.set_read_directory_path(): argument must be array of string")
      end
    end

    def self.set_write_directory(dir)
      if dir.is_a?(String) then
        @@write_directory = dir
      else
        raise VhdlImplementationError.new("VhdlFile.set_write_directory(): argument must be string")
      end
    end

    def self.set_extension(ext)
      if ext.is_a?(String) && /^\.\w+$/ =~ ext then
        @@filename_extension = ext
      else
        raise VhdlImplementationError.new("VhdlFile.set_extension(): argument error")
      end
    end

    def self.readDirectoryPath
        @@read_directory_path ||= [""]
        return @@read_directory_path
    end

    def self.read(fileName, *option)
      if fileName.is_a?(String) then
        dirlist = VhdlFile.readDirectoryPath()

        @@filename_extension ||= ".vhd"

        unless fileName =~ /\.\w+$/ then
          fileName += @@filename_extension if @@filename_extension
        end

        vhdl = VhdlSyntaxRule.new()
        for dir in dirlist do
          begin
            fullpath = "#{dir}#{fileName}"
            vmod = vhdl.parse(:file, fullpath, *option)
            if vmod.is_a?(VerilogModule) then
              vmod.setPortOnly(option.include?(:entity_only) || option.include?(:port_only))
            end
            return vmod
          rescue VhdlOpenError
          end
        end
      end
      raise VhdlOpenError.new("VhdlFile.read_port_only(): file open error = '#{fileName}'")
    end

    def self.read_port_only(fileName, *option)
      VhdlFile.read(fileName, :entity_only, *option)
    end

    def self.write(vmod, fileName=nil)
      if vmod.is_a?(String) then
        vmod = VerilogModule.find(vmod)
      end
      if (vmod.is_a?(VerilogModule) || vmod.is_a?(VhdlPackage)) && !fileName then
        @@filename_extension ||= ".vhd"
        fileName = vmod.name + @@filename_extension
      end
      if (vmod.is_a?(VerilogModule) || vmod.is_a?(VhdlPackage)) && fileName.is_a?(String) then
        @@write_directory ||= "."
        file = File.open("#{@@write_directory}/#{fileName}","w")
        vmod.to_vhdl.each {|line| file.puts(line)}
        file.close
        return nil
      else
        raise VerilogOpenError.new("VhdlFile.write(): argument error")
      end
    end

  #  def self.read_hierarchically(moduleName)
  #    vmod = VhdlFile.read(moduleName)
  #    instlist = vmod.findInstanceByName(/.*/)
  #    instlist.each do |inst| 
  #      submod = inst.moduleName 
  #      VhdlFile.read_hierarchically(submod) unless VerilogModule.find(submod)
  #    end
  #  end
  end
end
