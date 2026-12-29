# Copyright (c) 2017-2026 Junichiro Minamitani
# Supported by Verification Technology Inc.

module VRtlComposer
  module Groupable
    def setGroup(n)
      @groupName = n
    end

    def group
      @groupName
    end
  end
end
