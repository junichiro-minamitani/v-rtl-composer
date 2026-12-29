# Copyright (c) 2017-2026 Junichiro Minamitani
# Supported by Verification Technology Inc.

module VRtlComposer
  class SystemCLex

    def initialize(type, str, *option)
      @reader = SystemCLineReader.new(type, str)
      @buf = []
      @commentLevel = 0
      @skip = true
      @context = :find_start
    end

    def splitToTokenString(line)
      a = line.split(SystemCToken.separator())
      r = []
      a.each{|s| if /\S/ =~ s then r.push(s) end}
      return r
    end


    ## Strip comments and get the next token string

    def getTokenString
      begin
        # Read the next line if the buffer is empty
        while @buf.size == 0 
          @buf = splitToTokenString(@reader.readLine)
        end

        # Pop the next token from the buffer
        token = @buf.shift

        # Handle block comment removal
        if token == "/*" then
          @commentLevel += 1
        elsif token == "*/" then
          @commentLevel -= 1
        end
      end while @commentLevel > 0 || token == "*/"

      return token
    end


    ## Skip everything except port definitions and get the next token

    def getNextToken_port_only
      begin
        token = SystemCToken.new(getTokenString)

        case @context
        when :find_start
          case token.value
          when :template
            @context = :template
            @skip = false

          when :SC_MODULE
            @context = :sc_module
            @skip = false
          end

        when :template
          if token.value == :SC_MODULE then
            @context = :sc_module
            @skip = false
          end

        when :sc_module
          case token.value
          when :sc_in_clk, :sc_in, :sc_out, :sc_inout
            @context = :port_declaration
            @skip = false

          when :"{"
            @block_level ||= 0
            @block_level += 1
            if @block_level == 1 then
              @skip = true
              return token
            end

          when :"}"
            @block_level -= 1
            if @block_level == 0 then
              @skip = true
              @context = :find_start
              return token
            end
          end

        when :port_declaration
          if token.value == :";" then
            @context = :sc_module 
            @skip = true
            return token
          end

        end
      end while @skip

      return token
    end

    def getNextToken
      token = getNextToken_port_only
      return token.to_VerilogToken
    end


    def lineNumber
      return @reader.lineNumber
    end

    def currentLine
      return @reader.currentLine
    end

  end
end
