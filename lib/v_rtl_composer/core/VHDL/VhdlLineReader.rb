# Copyright (c) 2017-2026 Junichiro Minamitani
# Supported by Verification Technology Inc.

module VRtlComposer
  class VhdlLineReader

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
        raise VhdlOpenError
      end
      @currentLine = ""
      @skipSection = false
    end

    def fileOpen(fname)
      begin 
        fd = File.open(fname) 
        @fileStack.push(fd)
        @lineNumberStack.push(0)

      rescue Errno::ENOENT
        raise VhdlOpenError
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
            line = currentFile.readline.encode(:invalid => :replace, :undef => :replace, :replace => ' ', :universal_newline => true)
            incrementLineNumber
            if /--\s*skip_section_begin\s*$/ =~ line  || /--\s*(synthesis|synopsys|pragma)\s+(translate|synthesis)[_\s]off\s*$/ =~ line then
              @skipSection = true
            elsif /--\s*skip_section_end\s*$/ =~ line || /--\s*(synthesis|synopsys|pragma)\s+(translate|synthesis)[_\s]on\s*$/ =~ line then
              @skipSection = false
            end
            line = line.gsub(/("[^"]*?")|--.*$/){$1}

            if @skipSection then
              line = ""
            end

            @currentLine = line

            return line
          else
            raise VhdlEOFError
          end

        rescue EOFError
          currentFile.close
          backToParentFile
          return readLine
        end

      elsif @lineFromString
        if @currentLine == "" then
          line = @lineFromString
          line = line.sub(/\\\n/,"") # Remove line continuation newlines
          line = line.sub(/--.*\n/,"") # Strip line comments
          @currentLine = line
          return line
        else
          raise VhdlEOFError
        end

      else
        raise VhdlEOFError
      end
    end

  end
end
