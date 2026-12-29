# Copyright (c) 2017-2026 Junichiro Minamitani
# Supported by Verification Technology Inc.

module VRtlComposer
  class SystemCFile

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
        raise SystemCImplementationError.new("SystemCFile.set_read_directory_path(): argument must be array of string")
      end
    end

    def self.set_extension(ext)
      if ext.is_a?(String) && /^\.\w+$/ =~ ext then
        @@filename_extension = ext
      else
        raise SystemCImplementationError.new("SystemCFile.set_extension(): argument error")
      end
    end

    def self.readDirectoryPath
        @@read_directory_path ||= [""]
        return @@read_directory_path
    end

    def self.read_port_only(fileName, *option)
      if fileName.is_a?(String) then
        dirlist = SystemCFile.readDirectoryPath()

        @@filename_extension ||= ".cpp"

        unless fileName =~ /\w\.\w+$/ then
          fileName += @@filename_extension if @@filename_extension
        end

        systemc = SystemCSyntaxRule.new()
        for dir in dirlist do
          begin
            vmod = systemc.parse(:file, "#{dir}#{fileName}", *option)
            if vmod.is_a?(VerilogModule) then
              vmod.setPortOnly(true)
            end
            return vmod
          rescue SystemCOpenError
          end
        end
      end
      raise SystemCOpenError.new("SystemCFile.read_port_only(): file open error = '#{fileName}'")

    rescue Exception => e
      puts "#{fileName}: #{e}"
    end

  end
end
