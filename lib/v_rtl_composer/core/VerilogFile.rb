# Copyright (c) 2017-2026 Junichiro Minamitani
# Supported by Verification Technology Inc.

module VRtlComposer
  class VerilogFile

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
        raise VerilogImplementationError.new("VerilogFile.set_read_directory_path(): argument must be array of string")
      end
    end

    def self.set_write_directory(dir)
      if dir.is_a?(String) then
        @@write_directory = dir
      else
        raise VerilogImplementationError.new("VerilogFile.set_write_directory(): argument must be string")
      end
    end

    def self.set_extension(ext)
      if ext.is_a?(String) && /^\.\w+$/ =~ ext then
        @@filename_extension = ext
      else
        raise VerilogImplementationError.new("VerilogFile.set_extension(): argument error")
      end
    end

    def self.readDirectoryPath
        @@read_directory_path ||= [""]
        return @@read_directory_path
    end

    def self.read(fileName, *option)
      if fileName.is_a?(String) then
        dirlist = VerilogFile.readDirectoryPath()

        @@filename_extension ||= ".v"

        unless fileName =~ /\.\w+$/ then
          fileName += @@filename_extension if @@filename_extension
        end

        verilog = VerilogSyntaxRule.new()
        for dir in dirlist do
          begin
            vmod = verilog.parse(:file, "#{dir}#{fileName}", *option)
            if vmod.is_a?(VerilogModule) then
              vmod.setPortOnly(option.include?(:port_only))
            end
            return vmod
          rescue VerilogOpenError
          end
        end
      end
      raise VerilogOpenError.new("VerilogFile.read(): file open error = '#{fileName}'")
    end

    def self.read_port_only(fileName, *option)
      VerilogFile.read(fileName, :port_only, *option)
    end

    def self.write(vmod, fileName=nil)
      if vmod.is_a?(String) then
        vmod = VerilogModule.find(vmod)
      end
      if vmod.is_a?(VerilogModule) && !fileName then
        @@filename_extension ||= ".v"
        fileName = vmod.name + @@filename_extension
      end
      if vmod.is_a?(VerilogModule) && fileName.is_a?(String) then
        @@write_directory ||= "."
        file = File.open("#{@@write_directory}/#{fileName}","w")
        vmod.to_verilog.each {|line| file.puts(line)}
        file.close
        return nil
      else
        raise VerilogOpenError.new("VerilogFile.write(): argument error")
      end
    end

  #  def self.read_hierarchically(moduleName)
  #    vmod = VerilogFile.read(moduleName)
  #    instlist = vmod.findInstanceByName(/.*/)
  #    instlist.each do |inst| 
  #      submod = inst.moduleName 
  #      VerilogFile.read_hierarchically(submod) unless VerilogModule.find(submod)
  #    end
  #  end
  end
end
