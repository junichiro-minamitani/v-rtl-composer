# Copyright (c) 2017-2026 Junichiro Minamitani
# Supported by Verification Technology Inc.

module VRtlComposer
  class VerilogLineReader

    @@macroDefinitions = {}

    def initialize(type, s)
      if type == :file then
        @fileStack = []
        @lineNumberStack = []
        fileOpen(s)
        @lineFromString = nil
      elsif type == :string then
        @fileStack = nil
        @lineNumberStack = [0]
        @lineFromString = s
      else
        raise VerilogOpenError
      end
      @currentLine = ""
      @conditionalCompileFlag = []
      @skipSection = false
      @in_multi_line_comment = nil
    end

    def fileOpen(fname)
      begin 
        fd = File.open(fname) 
        @fileStack.push(fd)
        @lineNumberStack.push(0)

      rescue Errno::ENOENT
        raise VerilogOpenError
      end
    end

    def currentFile
      return @fileStack.last
    end

    def backToParentFile
      @fileStack.pop
      @lineNumberStack.pop
    end

    def fileName
      if @fileStack && @fileStack.last then
        return @fileStack.last.to_path
      else
        return ""
      end
    end

    def lineNumber
      return @lineNumberStack.last
    end

    def incrementLineNumber
      @lineNumberStack[-1] += 1
    end

    def currentLine
      return @currentLine
    end

    def readLine
      if @fileStack then
        begin
          if currentFile then
            line = ""

            # Join multiple lines if the line ends with \
            begin
              line = line.sub(/\\$/,"")  # Remove trailing \
              newline = currentFile.readline.encode(:invalid => :replace, :undef => :replace, :replace => ' ', :universal_newline => true)
              line += newline
              incrementLineNumber

              if /\/\/\s*skip_section_begin\s*$/ =~ line  || /\b(synopsys|synthesis|pragma)\s+(translate|synthesis)[_\s]off\b/ =~ line || /`protected/ =~ line    then
                @skipSection = true
                line = ""
              elsif /\/\/\s*skip_section_end\s*$/ =~ line || /\b(synopsys|synthesis|pragma)\s+(translate|synthesis)[_\s]on\b/ =~ line  || /`endprotected/ =~ line then
                @skipSection = false
                line = ""
              end
              line = line.sub(/(^.*?\*\/)|^.*$/){@in_multi_line_comment=!$1; ""} if @in_multi_line_comment
              line = line.gsub(/("[^"]*?")|\/\*.*?\*\/|\/\/.*$|(\/\*.*$)/){@in_multi_line_comment=$2; $1 || " "}
            end while /\\$/ =~ line

            line = compilerDirective(line)

            if @skipSection then
              line = ""
            end

            @currentLine = line

            return line
          else
            raise VerilogEOFError
          end

        rescue EOFError
          currentFile.close
          backToParentFile
          return readLine
        end

      elsif @lineFromString
        if @currentLine == "" then
          line = @lineFromString
          line = line.sub(/\\\n/,"")
          line = line.sub(/\/\/.*\n/,"")
          @currentLine = line
          return line
        else
          raise VerilogEOFError
        end

      else
        raise VerilogEOFError
      end
    end


    def beginConditionalCompileSection(flag)
      if flag then
        @conditionalCompileFlag.push(:compile)
      else
        @conditionalCompileFlag.push(:not_compiled_yet)
      end
    end

    def changeCondionalCompileFlag(flag)
      case @conditionalCompileFlag[-1] 
      when :compile
        @conditionalCompileFlag[-1] = :already_compiled
      when :already_compiled
        @conditionalCompileFlag[-1] = :already_compiled
      when :not_compiled_yet
        if flag then
          @conditionalCompileFlag[-1] = :compile
        else
          @conditionalCompileFlag[-1] = :not_compiled_yet
        end
      end
    end

    def toggleConditionalCompileFlag
      case @conditionalCompileFlag[-1] 
      when :compile
        @conditionalCompileFlag[-1] = :already_compiled
      when :already_compiled
        @conditionalCompileFlag[-1] = :already_compiled
      when :not_compiled_yet
        @conditionalCompileFlag[-1] = :compile
      end
    end

    def endConditionalCompileSection
      @conditionalCompileFlag.pop
    end

    def allConditionalCompileIsTrue
      @conditionalCompileFlag.each {|e| return false if e != :compile}
      return true
    end


    def compilerDirective(line)
      if r = /`ifdef\s+([_a-zA-Z]\w*)/.match(line) then
        macroName = r[1]
        isDefined = @@macroDefinitions[macroName]
        beginConditionalCompileSection(isDefined)
        line = ""
      elsif r = /`ifndef\s+([_a-zA-Z]\w*)/.match(line) then
        macroName = r[1]
        isNotDefined = !@@macroDefinitions[macroName]
        beginConditionalCompileSection(isNotDefined)
        line = ""
      elsif r = /`elsif\s+([_a-zA-Z]\w*)/.match(line) then
        macroName = r[1]
        isDefined = @@macroDefinitions[macroName]
        changeCondionalCompileFlag(isDefined)
        line = ""
      elsif /`else/ =~ line then
        toggleConditionalCompileFlag
        line = ""
      elsif /`endif/ =~ line then
        endConditionalCompileSection
        line = ""
      elsif /`protect/ =~ line then
        line = ""
      elsif /`endprotect/ =~ line then
        line = ""
      end

      if allConditionalCompileIsTrue then
        if r = /`define\s+([_a-zA-Z]\w*)(\(([^)]*)\))?\s+(.*$)/.match(line) then
          macroName = r[1]
          if r[3] then
            macroArg = r[3].split(",")
          else
            macroArg = []
          end
          expandString = r[4]
          @@macroDefinitions[macroName] = VerilogMacro.new(macroName,macroArg,expandString)
          line = ""
        elsif r = /`undef\s+([_a-zA-Z]\w*)/.match(line) then
          macroName = r[1]
          @@macroDefinitions.delete(macroName)
          line = ""
        elsif r = /`include\s+"([^\"]*)"/.match(line) then
          fileName = r[1]
          dirlist = VerilogFile.readDirectoryPath()
          for dir in dirlist do
            begin
              fileOpen("#{dir}/#{fileName}")
              return line = ""
            rescue VerilogOpenError
            end
          end
          raise VerilogSyntaxError.new("Include file is not found at line(#{lineNumber}): '#{line}'")
        elsif /`timescale/ =~ line then
          line = ""
        elsif /`begin_keywords/ =~ line then
          line = ""
        elsif /`end_keywords/ =~ line then
          line = ""
        elsif /`default_nettype/ =~ line then
          line = ""
        else # Macro expansion (macro invocation)
          while r = /`([_a-zA-Z]\w*)(\([^)]*\))?/.match(line) 
            macroName = r[1]
            if macroDefintion = @@macroDefinitions[macroName] then
              line = macroDefintion.match(line)
            else
              raise VerilogSyntaxError.new("Macro '#{macroName}' is not defined at line(#{lineNumber}): '#{line}'")
            end
          end
        end

        return line
      else
        return ""
      end
    end

    def self.define(macroString, expandString="")
        if r = /\s*([_a-zA-Z]\w*)(\(([^)]*)\))?/.match(macroString) then
          macroName = r[1]
          if r[3] then
            macroArg = r[3].split(",")
          else
            macroArg = []
          end
          @@macroDefinitions[macroName] = VerilogMacro.new(macroName,macroArg,expandString)
        end
    end

    def self.undef(macroName)
      @@macroDefinitions.delete(macroName)
    end


  end
end
