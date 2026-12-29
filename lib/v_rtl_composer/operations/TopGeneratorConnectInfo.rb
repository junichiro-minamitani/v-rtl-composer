# Copyright (c) 2017-2026 Junichiro Minamitani
# Supported by Verification Technology Inc.

module VRtlComposer
  class TopGeneratorConnectInfo
    def setType(n)
      @type = n
    end

    def setObjectType(n)
      @objectType = n
    end

    def setInstanceName(n)
      @instanceName = n
    end

    def setFindPattern(p)
      @findPattern = p
    end

    def setExpressionGenerator(e)
      @expressionGenerator = e
    end

    def setNameGenerator(n)
      @nameGenerator = n
    end

    def setOption(n)
      @option = n
    end

    def setExpression(e)
      @expression = e
    end

    def type
      @type
    end

    def objectType
      @objectType
    end

    def instanceName
      @instanceName
    end

    def findPattern
      @findPattern
    end

    def expressionGenerator
      @expressionGenerator
    end

    def nameGenerator
      @nameGenerator
    end

    def option
      @option
    end

    def concatenation
      @option
    end

    def expression
      @expression
    end

    def to_s
      args = []
      if @instanceName then
        if @instanceName.is_a?(Regexp) then
          args.push(@instanceName.source) 
        else
          args.push(@instanceName) 
        end
      end
      if @findPattern then
        if @findPattern.is_a?(Regexp) then
          args.push("/#{@findPattern.source}/") 
        elsif @findPattern.is_a?(Array) then
          @findPattern.each do|pat|
            if pat.is_a?(Regexp) then
              args.push("/#{pat.source}/") 
            elsif pat.is_a?(String) then
              args.push("\"#{pat}\"") 
            else
              args.push(pat) 
            end
          end
        elsif @findPattern.is_a?(String) then
          args.push("\"#{@findPattern}\"") 
        else
          args.push(@findPattern) 
        end
      end
      args.push(@nameGenerator) if @nameGenerator
      args.push(@option) if @option
      args.push(@expressionGenerator) if @expressionGenerator
      args.push(@expression) if @expression

      "#{@type}_#{@objectType}(#{args.join(',')})"
    end
  end
end
