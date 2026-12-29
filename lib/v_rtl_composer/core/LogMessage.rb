# Copyright (c) 2017-2026 Junichiro Minamitani
# Supported by Verification Technology Inc.

module VRtlComposer
  module LogMessage

    @@printBackTrace = nil

    def setPrintBackTrace
      @@printBackTrace = true
    end

    def printInfo(e)
      if e == "" then
        puts e
      else
        puts "INFO    #{Time.now.strftime('[%T]')} #{e}"
      end
    end

    def printWarning(e)
      puts "WARNING #{Time.now.strftime('[%T]')} #{e}"
    end

    def printError(e)
      STDERR.puts "ERROR   #{Time.now.strftime('[%T]')} #{e}"
      if @@printBackTrace && e.is_a?(StandardError) then
        e.backtrace.each{|m| STDERR.puts m}
      end
    end

  end
end
