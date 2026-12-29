# Copyright (c) 2017-2026 Junichiro Minamitani
# Supported by Verification Technology Inc.


## Bit range specification

module VRtlComposer
  module DSL
    def BitRange(left, right=nil)

      obj = BitRangeDefinition.new()
      obj.add(NumberConstant.new(left, :integer))

      if right.is_a?(Integer) then
        obj.add(:":")
        obj.add(NumberConstant.new(right, :integer))
      end

      return obj
    end

    ## Parse Verilog description from a string

    def read_verilog_string(text)
      verilog = VerilogSyntaxRule.new
      verilog.parse(:string, text)
    end

    ## Parse a Verilog expression from a string

    def verilog_expression(text)
      verilog = VerilogSyntaxRule.new
      verilog.parseExpression(text)
    end

    ## Parse VHDL description from a string

    def read_vhdl_string(text)
      vhdl = VhdlSyntaxRule.new
      vhdl.parse(:string, text)
    end

    ## Parse a VHDL expression from a string

    def vhdl_expression(text)
      vhdl = VhdlSyntaxRule.new
      vhdl.parseExpression(text)
    end


    ## TopGenerator command
    ## Connection: connection start point (InstancePort)

    def start_InstancePort(instName, findPattern, expressionGenerator=nil)
      info = TopGeneratorConnectInfo.new
      info.setType(:start)
      info.setObjectType(InstancePortArray)
      info.setInstanceName(instName)
      info.setFindPattern(findPattern)
      info.setExpressionGenerator(expressionGenerator)
      return info
    end

    ## TopGenerator command
    ## Connection: connection start point (ModulePort)

    def start_ModulePort(findPattern)
      info = TopGeneratorConnectInfo.new
      info.setType(:start)
      info.setObjectType(ModulePortArray)
      info.setFindPattern(findPattern)
      return info
    end

    ## TopGenerator command
    ## Connection: connection start net (Net)

    def start_Net(findPattern)
      info = TopGeneratorConnectInfo.new
      info.setType(:start)
      info.setObjectType(WireArray)
      info.setFindPattern(findPattern)
      return info
    end

    ## TopGenerator command
    ## Connection: generate connection net (Net)

    def generate_Net(nameGenerator=nil)
      info = TopGeneratorConnectInfo.new
      info.setType(:generate)
      info.setObjectType(WireArray)
      info.setNameGenerator(nameGenerator)
      return info
    end

    ## TopGenerator command
    ## Connection: find connection net (Net)

    def find_Net(nameGenerator=nil)
      info = TopGeneratorConnectInfo.new
      info.setType(:find)
      info.setObjectType(WireArray)
      info.setNameGenerator(nameGenerator)
      return info
    end

    ## TopGenerator command
    ## Connection: generate connection net (Net)

    def generate_ConcatenationNet(nameGenerator=nil)
      info = TopGeneratorConnectInfo.new
      info.setType(:generate)
      info.setObjectType(WireArray)
      info.setNameGenerator(nameGenerator)
      info.setOption(:concatenation)
      return info
    end

    def generate_Concatenation(nameGenerator=nil)
      generate_ConcatenationNet(nameGenerator)
    end

    ## TopGenerator command
    ## Connection: find connection net (Net)

    def find_ConcatenationNet(nameGenerator=nil)
      info = TopGeneratorConnectInfo.new
      info.setType(:find)
      info.setObjectType(WireArray)
      info.setNameGenerator(nameGenerator)
      info.setOption(:concatenation)
      return info
    end

    def find_Concatenation(nameGenerator=nil)
      find_ConcatenationNet(nameGenerator)
    end

    ## TopGenerator command
    ## Connection: set constant expression

    def set_Constant(expression)
      info = TopGeneratorConnectInfo.new
      info.setType(:set)
      info.setObjectType(NumberConstant)
      info.setExpression(expression)
      return info
    end

    ## TopGenerator command
    ## Connection: leave port open

    def leave_open
      info = TopGeneratorConnectInfo.new
      info.setType(:leave_open)
      info.setObjectType(WireArray)
      return info
    end

    ## TopGenerator command
    ## Connection: set constant expression

    def set_all_bit(value)
      info = TopGeneratorConnectInfo.new
      info.setType(:set_all_bit)
      info.setObjectType(NumberConstant)
      info.setExpression(value)
      return info
    end

    ## TopGenerator command
    ## Connection: find destination port (InstancePort)

    def find_InstancePort(instName, nameGenerator=nil, expressionGenerator=nil)
      info = TopGeneratorConnectInfo.new
      info.setType(:find)
      info.setObjectType(InstancePortArray)
      info.setInstanceName(instName)
      if nameGenerator.is_a?(Proc) then
        info.setNameGenerator(nameGenerator)
      else
        info.setFindPattern(nameGenerator)
      end
      info.setExpressionGenerator(expressionGenerator)
      return info
    end

    ## TopGenerator command
    ## Connection: generate destination port (InstancePort)
    ## generate_InstancePort(instName, nameGenerator=nil, option=nil, expressionGenerator=nil)
    ## generate_InstancePort(instName, option=nil, nameGenerator=nil, expressionGenerator=nil)

    def generate_InstancePort(instName, *args)
      info = TopGeneratorConnectInfo.new
      info.setType(:generate)
      info.setObjectType(InstancePortArray)
      info.setInstanceName(instName)
      args.each do |arg|
        if arg.is_a?(Symbol) then
          info.setOption(arg)
        else
          unless info.nameGenerator() then
            info.setNameGenerator(arg)
          else
            info.setExpressionGenerator(arg)
          end
        end
      end
      return info
    end

    ## TopGenerator command
    ## Connection: find destination port (ModulePort)

    def find_ModulePort(nameGenerator=nil)
      info = TopGeneratorConnectInfo.new
      info.setType(:find)
      info.setObjectType(ModulePortArray)
      info.setNameGenerator(nameGenerator)
      return info
    end

    ## TopGenerator command
    ## Connection: generate destination port (ModulePort)

    def generate_ModulePort(nameGenerator=nil)
      info = TopGeneratorConnectInfo.new
      info.setType(:generate)
      info.setObjectType(ModulePortArray)
      info.setNameGenerator(nameGenerator)
      return info
    end

    ## TopGenerator command
    ## Wrapper to create a nameGenerator

    def change_name(&nameGenerator)
      if nameGenerator then
        return nameGenerator
      else
        return nil
      end
    end

    ## TopGenerator command
    ## Wrapper to create an expressionGenerator

    def change_expression(&expressionGenerator)
      if expressionGenerator then
        return expressionGenerator
      else
        return nil
      end
    end

    ## TopGenerator command
    ## Wrapper to create an expressionGenerator for bit selection

    def BitSelect(left, right=nil)
      if right then
        lambda{|net| "#{net.name}[#{left}:#{right}]"}
      else
        lambda{|net| "#{net.name}[#{left}]"}
      end
    end
  end

  include DSL
  extend DSL
end
