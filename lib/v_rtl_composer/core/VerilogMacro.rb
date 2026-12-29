# Copyright (c) 2017-2026 Junichiro Minamitani
# Supported by Verification Technology Inc.

module VRtlComposer
  class VerilogMacro

    def initialize (macroName, argumentName, expandPattern)
      pattern = "(`#{macroName})\\s*"

      if argumentName.size > 0 then
        pattern += '\\('
        argumentName.each{|a| pattern += '([^,)]*)[,)]' }
      end

      @regpat = Regexp.new(pattern)
      @argments = argumentName
      @expand = expandPattern
    end

    def match(line)
      if result = @regpat.match(line) then
        oldString = result[1]
        expandString = @expand
        for i in 1..@argments.length do
          expandString = expandString.gsub(@argments[i-1],result[i+1])
        end
        return line.sub(oldString, expandString)
      else
        return nil
      end
    end

  end
end
