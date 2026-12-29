# Copyright (c) 2017-2026 Junichiro Minamitani
# Supported by Verification Technology Inc.

module VRtlComposer
  class SystemCLineReader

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
        raise SystemCOpenError
      end
      @currentLine = ""
      @conditionalCompileFlag = []
      @skipSection = false
    end

    def fileOpen(fname)
      begin 
        fd = File.open(fname) 
        @fileStack.push(fd)
        @lineNumberStack.push(0)

      rescue Errno::ENOENT
        raise SystemCOpenError
      end
    end

    def currentFile
      return @fileStack.last
    end

    def backToParentFile
      @fileStack.pop
      @lineNumberStack.pop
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

            # Join continuation lines ending with \
            begin
              line = line.sub(/\\$/,"")  # Remove trailing \
              newline = currentFile.readline.encode(:invalid => :replace, :undef => :replace, :replace => ' ', :universal_newline => true)
              line += newline
              incrementLineNumber
              if /\/\/\s*skip_section_begin\s*$/ =~ line then
                @skipSection = true
              elsif /\/\/\s*skip_section_end\s*$/ =~ line then
                @skipSection = false
              end
              line = line.sub(/\/\/.*$/,"") # Strip line comments
            end while /\\$/ =~ line

            line = compilerDirective(line)

            if @skipSection then
              line = ""
            end

            @currentLine = line

            return line
          else
            raise SystemCEOFError
          end

        rescue EOFError
          currentFile.close
          backToParentFile
          return readLine
        end

      elsif @lineFromString
        if @currentLine == "" then
          line = line.sub(/\\\n/,"")
          line = line.sub(/\/\/.*\n/,"")
          @currentLine = line
          return line
        else
          # Hack: need to read the next character to detect the end of input
          @lineFromString = nil
          return ";"
        end

      else
        raise SystemCEOFError
      end
    end


    def beginConditionalCompileSection(f)
      @conditionalCompileFlag.push(f)
    end

    def toggleConditionalCompileFlag
      @conditionalCompileFlag[-1] = !@conditionalCompileFlag[-1]
    end

    def endConditionalCompileSection
      @conditionalCompileFlag.pop
    end

    def allConditionalCompileIsTrue
      @conditionalCompileFlag.each {|e| return false unless e}
      return true
    end


    def compilerDirective(line)
      if r = /#\s*ifdef\s+([_a-zA-Z]\w*)/.match(line) then
        macroName = r[1]
        isDefined = @@macroDefinitions[macroName]
        beginConditionalCompileSection(isDefined)
        line = ""
      elsif r = /#\s*ifndef\s+([_a-zA-Z]\w*)/.match(line) then
        macroName = r[1]
        isNotDefined = !@@macroDefinitions[macroName]
        beginConditionalCompileSection(isNotDefined)
        line = ""
      elsif r = /#\s*elsif\s+([_a-zA-Z]\w*)/.match(line) then
        endConditionalCompileSection
        macroName = r[1]
        isDefined = @@macroDefinitions[macroName]
        beginConditionalCompileSection(isDefined)
        line = ""
      elsif /#\s*else/ =~ line then
        toggleConditionalCompileFlag
        line = ""
      elsif /#\s*endif/ =~ line then
        endConditionalCompileSection
        line = ""
      end

      if allConditionalCompileIsTrue then
        if r = /#\s*define\s+([_a-zA-Z]\w*)(\(([^)]*)\))?\s+(.*$)/.match(line) then
          macroName = r[1]
          if r[3] then
            macroArg = r[3].split(",")
          else
            macroArg = []
          end
          expandString = r[4]
          @@macroDefinitions[macroName] = SystemCMacro.new(macroName,macroArg,expandString)
          line = ""
        elsif r = /#\s*undef\s+([_a-zA-Z]\w*)/.match(line) then
          macroName = r[1]
          @@macroDefinitions.delete(macroName)
          line = ""
        elsif r = /#\s*include\s+"([^\"]*)"/.match(line) then
          fileName = r[1]
          unless fileName == "systemc.h" then
            dirlist = SystemCFile.readDirectoryPath()
            for dir in dirlist do
              begin
                fileOpen("#{dir}/#{fileName}")
                return line = ""
              rescue SystemCOpenError
              end
            end
            raise SystemCSyntaxError.new("Include file is not found at line(#{lineNumber}): '#{line}'")
          else
            #puts "Compiler directive '#include \"systemc.h\"' is ignored."
          end
        else 
          # Macro expansion (macro invocation)
          begin
            replaced = false
            @@macroDefinitions.each do |macroName, macroDefinition|
              if expandedLine = macroDefinition.match(line) then
                line = expandedLine
                replaced = true
              end
            end
          end while replaced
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
          @@macroDefinitions[macroName] = SystemCMacro.new(macroName,macroArg,expandString)
        end
    end

    def self.undef(macroName)
      @@macroDefinitions.delete(macroName)
    end


  end
end
