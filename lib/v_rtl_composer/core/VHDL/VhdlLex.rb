# Copyright (c) 2017-2026 Junichiro Minamitani
# Supported by Verification Technology Inc.

module VRtlComposer
  class VhdlLex

    def initialize(type, str, *option)
      @reader = VhdlLineReader.new(type, str)
      @buf = []
      @commentLevel = 0
      if option.include?(:entity_only) || option.include?(:port_only) then
        @entity_only = true
        @skip = false
        @context = :find_start
      else
        @entity_only = false
      end
    end

    def splitToTokenString(line)
      a = line.split(VhdlToken.separator())
      r = []
      a.each{|s| if /\S/ =~ s then r.push(s) end}
      return r
    end


    ## Get the next token string

    def getTokenString
      # Read the next line if the buffer is empty
      while @buf.size == 0 
        @buf = splitToTokenString(@reader.readLine)
      end
      # Pop the next token from the buffer
      token = @buf.shift
      return token
    end


    ## Skip everything except entity definitions and get the next token

    def getNextToken_EntityOnly
        begin
          token = VhdlToken.new(getTokenString)

          case @context
          when :find_start
            case token.value
            when :entity
              @context = :entity
              @skip = false
            end

          when :entity
            if token.value == :end then
              @context = :entity_end
            end

          when :entity_end
            if token.value == :";" then
              @context = :find_start 
              @skip = true
            end
            #return token.to_VerilogToken
            return token
          end
        end while @skip

        # Convert to VerilogToken for direct VerilogModule creation
        #return token.to_VerilogToken
        return token

      rescue VhdlEOFError
        return VhdlToken.new.end_of_file()
    end


    ## Get the next token object

    def getNextToken
        unless @entity_only then
          # Parse everything (default)
          token = VhdlToken.new(getTokenString)
        else
          # Skip everything except module ports (optional)
          token = getNextToken_EntityOnly
        end

        token.setFileName(fileName)
        token.setLineNumber(lineNumber)

        return token

      rescue VhdlEOFError
        return VhdlToken.new.end_of_file()
    end

    def lineNumber
      return @reader.lineNumber
    end

    def fileName
      return @reader.fileName
    end

    def currentLine
      return @reader.currentLine
    end

  end
end
