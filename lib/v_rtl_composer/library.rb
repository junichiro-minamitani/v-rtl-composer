# Copyright (c) 2017-2026 Junichiro Minamitani
# Supported by Verification Technology Inc.

# Compatibility shim for legacy `require ".../v_rtl_composer/library.rb"` callers.
# Includes VRtlComposer into the top-level namespace for backward compatibility.
require_relative "../v_rtl_composer"
include VRtlComposer
