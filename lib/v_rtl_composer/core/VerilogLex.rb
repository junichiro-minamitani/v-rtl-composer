# Copyright (c) 2017-2026 Junichiro Minamitani
# Supported by Verification Technology Inc.

module VRtlComposer
  class VerilogLex

    def initialize(type, str, *option)
      @reader = VerilogLineReader.new(type, str)
      @buf = []
      if option.include?(:port_only) then
        @port_only = true
        @skip = true
        @context = :find_start
      else
        @port_only = false
      end
      @parse_all_params = option.include?(:all_parameter)
      @disable_parse_params = nil
      @parse_function = option.include?(:function)
      @parse_variable = option.include?(:variable)
    end

    def splitToTokenString(line)
      a = line.split(VerilogToken.separator())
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


    ## Skip everything except port declarations and get the next token

    def getNextToken_ModulePortOnly
        begin
          token = VerilogToken.new(getTokenString)

          case @context
          when :find_start
            case token.value
            when :module
              @context = :module
              @skip = false

            when :endmodule
              @skip = false

            when :parameter , :localparam
              @context = :parameter
              @skip = @disable_parse_params

            when :input , :output, :inout
              @context = :port
              @skip = false
              @disable_parse_params = !@parse_all_params

            when :reg , :wire, :integer
              @context = :variable
              @skip = !@parse_variable

            when :function
              @context = :function
              @skip = !@parse_function

            when :task
              @context = :task
              @skip = true
            end

          when :module, :port
            if token.value == :";" then
              @context = :find_start 
              @skip = true
            elsif token.value == :input || token.value == :output || token.value == :inout then
              @disable_parse_params = !@parse_all_params
            end
            return token

          when :parameter
            if token.value == :";" then
              @context = :find_start 
              @skip = true
            end
            return token unless @disable_parse_params

          when :variable
            if token.value == :";" then
              @context = :find_start 
              @skip = true
            end
            return token if @parse_variable

          when :function
            if token.value == :endfunction then
              @context = :find_start 
              @skip = true
            end
            return token if @parse_function

          when :task
            @context = :find_start if token.value == :endtask

          end
        end while @skip

        return token

      rescue VerilogEOFError
        return VerilogToken.new.end_of_file()
    end


    ## Get the next VerilogToken object

    def getNextToken
        unless @port_only then
          # Parse everything (default)
          token = VerilogToken.new(getTokenString)
        else
          # Skip everything except module ports (optional)
          token = getNextToken_ModulePortOnly
        end

        token.setFileName(fileName)
        token.setLineNumber(lineNumber)

        return token

      rescue VerilogEOFError
        return VerilogToken.new.end_of_file()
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
