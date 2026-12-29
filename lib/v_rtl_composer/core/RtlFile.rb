# Copyright (c) 2017-2026 Junichiro Minamitani
# Supported by Verification Technology Inc.
require 'fileutils'

module VRtlComposer
  class RtlFile
    extend LogMessage
    include LogMessage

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
        raise VerilogImplementationError.new("RtlFile.set_read_directory_path(): argument must be array of string")
      end
      # Set search paths for include files
      VerilogFile.set_read_directory_path(@@read_directory_path)
      VhdlFile.set_read_directory_path(@@read_directory_path)
      SystemCFile.set_read_directory_path(@@read_directory_path)
    end

    @@write_file_format = :verilog

    def self.set_write_directory(dir)
      if dir.is_a?(String) then
        @@write_directory = dir
      else
        raise VerilogImplementationError.new("RtlFile.set_write_directory(): argument must be string")
      end
    end

    def self.set_write_format_verilog
      @@write_file_format = :verilog
    end

    def self.set_write_format_vhdl
      @@write_file_format = :vhdl
    end

    def self.write_format
      @@write_file_format
    end

    @@verilog_filename_extension_list = [".v", ".sv", ".vp"]
    @@verilog_include_filename_extension_list = [".vh", ".svh", ".inc", ".h"]
    @@vhdl_filename_extension_list = [".vhd", ".vhdl"]
    @@systemc_filename_extension_list = [".sc", ".cpp"]

    def self.set_verilog_file_extensions(*ext_list)
      @@verilog_filename_extension_list = []
      ext_list.each do |ext|
          if ext.is_a?(String) && /^\.\w+$/ =~ ext then
            @@verilog_filename_extension_list.push(ext)
          else
            raise VerilogImplementationError.new("RtlFile.set_verilog_file_extensions(): argument error")
          end
      end
    end

    def self.set_verilog_include_file_extensions(*ext_list)
      @@verilog_include_filename_extension_list = []
      ext_list.each do |ext|
          if ext.is_a?(String) && /^\.\w+$/ =~ ext then
            @@verilog_include_filename_extension_list.push(ext)
          else
            raise VerilogImplementationError.new("RtlFile.set_verilog_include_file_extensions(): argument error")
          end
      end
    end

    def self.set_vhdl_file_extensions(*ext_list)
      @@vhdl_filename_extension_list = []
      ext_list.each do |ext|
          if ext.is_a?(String) && /^\.\w+$/ =~ ext then
            @@vhdl_filename_extension_list.push(ext)
          else
            raise VerilogImplementationError.new("RtlFile.set_vhdl_file_extensions(): argument error")
          end
      end
    end

    def self.set_systemc_file_extensions(*ext_list)
      @@systemc_filename_extension_list = []
      ext_list.each do |ext|
          if ext.is_a?(String) && /^\.\w+$/ =~ ext then
            @@systemc_filename_extension_list.push(ext)
          else
            raise VerilogImplementationError.new("RtlFile.set_systemc_file_extensions(): argument error")
          end
      end
    end

    def self.readDirectoryPath
        @@read_directory_path ||= [""]
        return @@read_directory_path
    end


    def self.file_search(fileName, ext_list)
      ext_list.each do |ext|
        complete_path = fileName + ext
        if FileTest.readable?(complete_path) then
          return complete_path
        end
      end
      return false
    end

    def self.read(fileName, *option)
      if fileName.is_a?(String) then
        # If the module has already been loaded
        if vmod = VerilogModule.find(fileName) then
          return vmod
        end

        # Determine file type from extension
        file_type = nil
        if m = /[\w\s]+(\.\w+)$/.match(fileName) then
          if @@verilog_filename_extension_list.index{|ext| ext.casecmp?(m[1])} then
            file_type = :verilog
          elsif @@vhdl_filename_extension_list.index{|ext| ext.casecmp?(m[1])} then
            file_type = :vhdl
          elsif @@systemc_filename_extension_list.index{|ext| ext.casecmp?(m[1])} then
            file_type = :systemc
          else
            raise VerilogOpenError.new("RtlFile.read(): file type is not supported: '#{fileName}'")
          end
        end

        for dir in RtlFile.readDirectoryPath() do
          # Verify file existence
          if file_type then
            complete_path = "#{dir}#{fileName}"
            next unless RtlFile.file_search(complete_path, [""]) 
          else
            full_path = "#{dir}#{fileName}"
            if complete_path = RtlFile.file_search(full_path, @@verilog_filename_extension_list) then
              file_type = :verilog
            elsif complete_path = RtlFile.file_search(full_path, @@vhdl_filename_extension_list) then
              file_type = :vhdl
            elsif complete_path = RtlFile.file_search(full_path, @@systemc_filename_extension_list) then
              file_type = :systemc
            else
              next
            end
          end

          begin
            case file_type
            when :verilog
              vmod = VerilogFile.read(complete_path, *option)
            when :vhdl
              vmod = VhdlFile.read(complete_path, *option)
            when :systemc
              vmod = SystemCFile.read_port_only(complete_path)
            end
            return vmod
          rescue VerilogOpenError, VhdlOpenError
          end
        end
      end
      raise VerilogOpenError.new("RtlFile.read(): file open error = '#{fileName}'")

    end

    def self.read_port_only(fileName, *option)
      RtlFile.read(fileName, :port_only, *option)
    end


    def self.write(vmod, fileName=nil)
      if vmod.is_a?(String) then
        vmod = VerilogModule.find(vmod)
      end

      unless fileName.is_a?(String) then
        if vmod.is_a?(VerilogModule) then
          case vmod.fileType
          when :verilog
            fileName = vmod.name + @@verilog_filename_extension_list[0]
          when :vhdl
            fileName = vmod.name + @@vhdl_filename_extension_list[0]
          when :systemc
            raise VerilogOpenError.new("RtlFile.write(): not support System C")
          else
            case @@write_file_format
            when :verilog
              fileName = vmod.name + @@verilog_filename_extension_list[0]
            when :vhdl
              fileName = vmod.name + @@vhdl_filename_extension_list[0]
            else
              raise VerilogOpenError.new("RtlFile.write(): unknown file format: #{vmod.fileType}")
            end
          end
        elsif vmod.is_a?(VhdlPackage) then
          fileName = vmod.name + @@vhdl_filename_extension_list[0]
        end
      end

      if vmod.is_a?(VerilogModule) || vmod.is_a?(VhdlPackage) then
        @@write_directory ||= "."
        file = File.open("#{@@write_directory}/#{fileName}","w")
        case vmod.fileType
        when :verilog
          vmod.to_verilog.each {|line| file.puts(line)}
        when :vhdl
          vmod.to_vhdl.each {|line| file.puts(line)}
        when :systemc
          raise VerilogOpenError.new("RtlFile.write(): not support System C")
        else
          case @@write_file_format
          when :verilog
            vmod.to_verilog.each {|line| file.puts(line)}
          when :vhdl
            vmod.to_vhdl.each {|line| file.puts(line)}
          else
            raise VerilogOpenError.new("RtlFile.write(): unknown file format")
          end
        end
        file.close
        return nil
      else
        raise VerilogOpenError.new("RtlFile.write(): argument error")
      end
    end

    def self.append(vmod, fileName)
      if vmod.is_a?(String) then
        vmod = VerilogModule.find(vmod)
      end

      if vmod.is_a?(VerilogModule) || vmod.is_a?(VhdlPackage) then
        file = File.open(fileName,"a")
        case vmod.fileType
        when :verilog
          file.puts("")
          vmod.to_verilog.each {|line| file.puts(line)}
        when :vhdl
          file.puts("")
          vmod.to_vhdl.each {|line| file.puts(line)}
        else
          case @@write_file_format
          when :verilog
            vmod.to_verilog.each {|line| file.puts(line)}
          when :vhdl
            vmod.to_vhdl.each {|line| file.puts(line)}
          else
            raise VerilogOpenError.new("RtlFile.append(): unknown file format")
          end
        end
        file.close
        return nil
      else
        raise VerilogOpenError.new("RtlFile.append(): argument error")
      end
    end

  #  def self.read_hierarchically(moduleName, hierLevel=nil, param_list=[])
  #    if hierLevel.is_a?(Integer) then
  #      if hierLevel == 0 then
  #        vmod = RtlFile.read(moduleName, :port_only)
  #        suboption = 0
  #      elsif hierLevel >= 1 then
  #        vmod = RtlFile.read(moduleName)
  #        suboption = hierLevel - 1
  #      end
  #    elsif hierLevel == :top_only then
  #      vmod = RtlFile.read(moduleName)
  #      suboption = 0
  #    else
  #      vmod = RtlFile.read(moduleName)
  #      suboption = hierLevel
  #    end
  #    param_list.each {|para| vmod.add(para)}
  #    vmod.build
  #
  #    if instlist = vmod.findInstanceByName(/.*/) then
  #      instlist.each do |inst| 
  #        submod = inst.moduleName 
  #        RtlFile.read_hierarchically(submod, suboption, inst.parameterArgumentList)
  #      end
  #    end
  #  end
  #  
  #  def self.read_all(moduleName, hierLevel=nil)
  #    RtlFile.read_hierarchically(moduleName, hierLevel)
  #  end

    # Sort VHDL package files in load order based on package dependencies

    def self.sort_vhdl_package_file_by_dependency(package_file_list, vhdl_file_list)

      dependency_hash = {}
      package_file_list.each do |file_name|
        File.open(file_name, 'r') do |file|
          package_name = nil
          use_name_list = []

          file.each do |line|
            input_line = line.encode(:invalid => :replace, :undef => :replace, :replace => ' ', :universal_newline => true)
            if m = /\bpackage\s+(\w+)\s+is\b/i.match(input_line) then
              package_name = m[1].downcase
              if !dependency_hash[package_name] then
                dependency_hash[package_name] = {:order => 10, :package => package_name, :use => use_name_list, :file => file_name, :import => false}
                use_name_list = []
              end
            elsif m = /\buse\s+(\w+)\s*\.\s*(\w+)\s*\.\s*\w+\s*;/i.match(input_line) then
              unless m[1] =~ /^ieee$|^std$/i then
                use_name_list << m[2].downcase
              end
            end
          end
        end
      end

      vhdl_file_list.each do |file_name|
        File.open(file_name, 'r') do |file|
          file.each do |line|
            input_line = line.encode(:invalid => :replace, :undef => :replace, :replace => ' ', :universal_newline => true)
            if m = /\buse\s+(\w+)\s*\.\s*(\w+)\s*\.\s*\w+\s*;/i.match(input_line) then
              unless m[1] =~ /^ieee$|^std$/i then
                package_name = m[2].downcase
                if package_info = dependency_hash[package_name] then
                  package_info[:import] = true
                end
              end
            end
          end
        end
      end

      check_order = lambda {|package_name, new_order, new_import|
        if package_info = dependency_hash[package_name] then
          old_order = package_info[:order]
          old_import = package_info[:import]
          if old_order >= new_order then
            package_info[:order] = new_order
          end
          if new_import && !old_import then
            package_info[:import] = new_import
          end
          if old_order >= new_order || new_import && !old_import then
            package_info[:use].each do |use_package_name|
              check_order.call(use_package_name, new_order-1, new_import)
            end
          end
        end
      }

      unused_list = []
      dependency_hash.each{|package_name, package_info| unused_list.push(package_name) unless package_info[:import]}
      unused_list.each{|unused_package_name| dependency_hash.delete(unused_package_name)} unless $read_all_vhdl_packages

      dependency_hash.each{|package_name, package_info| check_order.call(package_name, package_info[:order], package_info[:import])}
      package_file_list = dependency_hash.values.sort{|a,b| a[:order] <=> b[:order]}

      package_file_list.map{|info| info[:file]}.uniq
    end

    # For Verilog, check both extension and file contents,
    # because include files may also use the .v extension.
    # For VHDL, check both extension and file contents,
    # to distinguish files containing package definitions.

    def self.get_file_type(filename)
      file_type = nil

      test_file_type = lambda {|pattern1, file_type1, pattern2, file_type2|
          File.open(filename, 'r') do |file|
            file.each do |line|
              input_line = line.encode(:invalid => :replace, :undef => :replace, :replace => ' ', :universal_newline => true)
              if pattern1 =~ input_line then
                return file_type1
              elsif pattern2 && pattern2 =~ input_line then
                return file_type2
              end
            end
          end
          if pattern2.nil? then
            return file_type2
          else
            return false
          end
      }

      if m = /[\w\s]+(\.\w+)$/.match(filename) then
        if @@verilog_filename_extension_list.index{|ext| ext.casecmp?(m[1])} then
          test_file_type.call(/\bmodule\b/, :verilog, nil, :verilog_include)
        elsif @@vhdl_filename_extension_list.index{|ext| ext.casecmp?(m[1])} then
          test_file_type.call(/\bentity\b/i, :vhdl, /\bpackage\b/i, :vhdl_package)
        elsif @@verilog_include_filename_extension_list.index{|ext| ext.casecmp?(m[1])} then
          return :verilog_include
        else
          return false
        end
      end
    end

    # Hierarchically read RTL files from directories

    def self.read_from_directory(dir_list, file_list=nil, ignore_dir_list=nil, revert_to_backup=false)

      # Read from the parent directory of sources_1
      if dir_list.is_a?(Array) then
        new_dir_list = []
        dir_list.each do |dir_path| 
          orig_dir_name = File.expand_path(dir_path)
          dir_name = File.dirname(orig_dir_name)
          base_name = File.basename(orig_dir_name)
          if base_name =~ /^sources_\d+$/i then
            if content = Dir.glob("#{dir_name}/*") then
              content.each do |subdir_name|
                if subdir_name =~ /\bsim_\d+$/ then
                  next
                elsif subdir_name =~ /\bconstrs_\d+$/ then
                  next
                else
                  new_dir_list << subdir_name
                end
              end
            end
          else
            new_dir_list << orig_dir_name
          end
        end
        dir_list = new_dir_list.uniq
      end

      package_file_list = []
      vhdl_file_list = []
      read_file_list = []
      read_directory_hash = {}
      ignore_dirlist = []

      add_to_read_file_list = lambda{|file_name|
        case file_type = RtlFile.get_file_type(file_name) 
        when :vhdl_package
          package_file_list.push(file_name)
        when :vhdl
          read_file_list.push(file_name)
          vhdl_file_list.push(file_name)
        when :verilog
          read_file_list.push(file_name)
        end
        file_type
      }

      search_directory = lambda{|dir_path|
        if File.directory?(dir_path) && (content = Dir.glob("#{dir_path}/*")) then
          content.each do |file_name|
            if !File.directory?(file_name) then
              case add_to_read_file_list.call(file_name)
              when :verilog, :verilog_include, :vhdl, :vhdl_package
                read_directory_hash[dir_path] ||= true
              end
            end
          end
          content.each do |file_name|
            if File.directory?(file_name) then
              if !ignore_dirlist.include?(file_name) then
                search_directory.call(file_name)
              end
            end
          end
        end
      }


      # search directory in hierarchically
      if dir_list.is_a?(Array) then
        if ignore_dir_list.is_a?(Array) then
          ignore_dirlist = ignore_dir_list.map{|dir_path| File.expand_path(dir_path)} 
        end
        dir_list.each{|dir_path| search_directory.call(File.expand_path(dir_path))}
      end

      # add additional files
      if file_list.is_a?(Array) then
        file_list.each do |file_name| 
          fullpath = File.expand_path(file_name)
          dirpath = File.dirname(fullpath)
          if !ignore_dirlist.include?(dirpath) then
            add_to_read_file_list.call(fullpath)
            read_directory_hash[dirpath] ||= true
          end
        end
      end

      # include directory path
      RtlFile.set_read_directory_path(read_directory_hash.keys)

      # revert when backup file exist
      if revert_to_backup then
        read_file_list.each do |file|
          backup = "#{file}.bak"
          if FileTest.exist?(backup) then
            printInfo("revert to backup: '#{file}'")
            FileUtils.mv(backup, file)
          end
        end
      end

      # sort VHDL package files by dependency
      package_file_list = sort_vhdl_package_file_by_dependency(package_file_list, vhdl_file_list) unless package_file_list.empty?

      # read all RTL files
      (package_file_list + read_file_list).each do |file_name| 
        begin
          printInfo("Reading #{file_name}")
          RtlFile.read(file_name)
        rescue => e
          printError(e)
          begin
            RtlFile.read(file_name, :port_only)
          rescue => e
            printError("Skip reading '#{file_name}'")
          end
        end
      end

    end

  end
end
