# Copyright (c) 2017-2026 Junichiro Minamitani
# Supported by Verification Technology Inc.


############### std_logic_1164  ##################

module VRtlComposer
  class Std_logic_1164_to_stdlogicvector
    def eval(arg,env)
      arg[0].eval(env)
    end

    def bitWidth(arg,env)
      arg[0].bitWidth(env)
    end

    def typeBitWidth(arg,env)
      bitWidth(arg,env)
    end
  end

  class Std_logic_1164_rising_edge
    def eval(arg,env)
      raise VerilogNotConstantExpression.new("rising_edge() is not constant")
    end

    def bitWidth(arg,env)
      1
    end

    def typeBitWidth(arg,env)
      bitWidth(arg,env)
    end
  end

  class Std_logic_1164_falling_edge < Std_logic_1164_rising_edge
    def eval(arg,env)
      raise VerilogNotConstantExpression.new("falling_edge() is not constant")
    end
  end

  class Std_logic_1164_std_logic_vector
    def eval(arg,env)
      arg[0].eval(env)
    end

    def bitWidth(arg,env)
      arg[1].eval(env)
    end

    def typeBitWidth(arg,env)
      bitWidth(arg,env)
    end
  end

  ############### type conversion ######################

  class Type_convertion_to_integer
    def eval(arg,env)
      arg[0].eval(env).to_i
    end

    def bitWidth(arg,env)
      32
    end

    def typeBitWidth(arg,env)
      :integer
    end
  end

  class Type_convertion_to_real
    def eval(arg,env)
      arg[0].eval(env)
    end

    def bitWidth(arg,env)
      64
    end

    def typeBitWidth(arg,env)
      :real
    end
  end

  class Type_convertion
    def eval(arg,env)
      arg[0].eval(env)
    end

    def bitWidth(arg,env)
      arg[0].bitWidth(env)
    end

    def typeBitWidth(arg,env)
      bitWidth(arg,env)
    end
  end

  ############### numeric_std ######################

  class Numeric_std_Rotate_Left
    def eval(arg,env)
      e1 = arg[0].eval(env)
      e2 = arg[1].eval(env)
      mask = arg[0].validBitMask(env)
      ((e1 << e2) & mask) | ((mask & e1) >> (bitWidth(arg,env)-e2))
    end

    def bitWidth(arg,env)
      arg[0].bitWidth(env)
    end

    def typeBitWidth(arg,env)
      bitWidth(arg,env)
    end
  end

  class Numeric_std_Rotate_Right
    def eval(arg,env)
      e1 = arg[0].eval(env)
      e2 = arg[1].eval(env)
      mask = arg[0].validBitMask(env)
      ((e1 & mask) >> e2) | ((e1 << (bitWidth(arg,env)-e2)) & mask)
    end
  end

  class Numeric_std_Resize
    def eval(arg,env)
      arg[0].eval(env)
    end

    def bitWidth(arg,env)
      arg[1].eval(env)
    end

    def typeBitWidth(arg,env)
      bitWidth(arg,env)
    end
  end

  ############### std_logic_arith ######################

  class Std_logic_arith_conv_integer < Std_logic_1164_std_logic_vector
    def typeBitWidth(arg,env)
      :integer
    end
  end


  class Std_logic_arith_shl
    def eval(arg,env)
      arg[0].eval(env) << arg[1].eval(env)
    end

    def bitWidth(arg,env)
      arg[0].bitWidth(env)
    end

    def typeBitWidth(arg,env)
      bitWidth(arg,env)
    end
  end

  class Std_logic_arith_shr < Std_logic_arith_shl
    def eval(arg,env)
      arg[0].eval(env) >> arg[1].eval(env)
    end
  end

  class Std_logic_arith_signed
    def eval(arg,env)
      arg[0].eval(env)
    end

    def bitWidth(arg,env)
      arg[0].bitWidth(env)
    end

    def typeBitWidth(arg,env)
      :integer
    end
  end

  class Std_logic_arith_unsigned < Std_logic_arith_signed
  end

  class Std_logic_arith_ext
    def eval(arg,env)
      arg[0].eval(env)
    end

    def bitWidth(arg,env)
      arg[1].eval(env)
    end

    def typeBitWidth(arg,env)
      bitWidth(arg,env)
    end
  end

  class Std_logic_arith_sxt
    def eval(arg,env)
      val = arg[0].eval(env)
      vbm = arg[0].validBitMask(env)
      msb = val & (vbm & (~vbm >> 1))
      msb == 0 ? val : -val
    end

    def bitWidth(arg,env)
      arg[1].eval(env)
    end

    def typeBitWidth(arg,env)
      bitWidth(arg,env)
    end
  end

  ####################### std_logic_misc #########################

  class Std_logic_misc_or_reduce
    def eval(arg,env)
      (arg[0].eval(env) == 0) ? 0 : 1
    end

    def bitWidth(arg,env)
      1
    end

    def typeBitWidth(arg,env)
      bitWidth(arg,env)
    end
  end

  class Std_logic_misc_nor_reduce
    def eval(arg,env)
      (arg[0].eval(env) == 0) ? 1 : 0
    end

    def bitWidth(arg,env)
      1
    end

    def typeBitWidth(arg,env)
      bitWidth(arg,env)
    end
  end

  class Std_logic_misc_and_reduce
    def eval(arg,env)
      val = arg[0].eval(env)
      bm = arg[0].validBitMask(env)
      (bm == (bm & val)) ? 1 : 0 
    end

    def bitWidth(arg,env)
      1
    end

    def typeBitWidth(arg,env)
      bitWidth(arg,env)
    end
  end

  class Std_logic_misc_nand_reduce
    def eval(arg,env)
      val = arg[0].eval(env)
      bm = arg[0].validBitMask(env)
      (bm == (bm & val)) ? 0 : 1 
    end

    def bitWidth(arg,env)
      1
    end

    def typeBitWidth(arg,env)
      bitWidth(arg,env)
    end
  end

  class Std_logic_misc_xor_reduce
    def eval(arg,env)
      val = arg[0].eval(env)
      bm = arg[0].validBitMask(env)
      result = 0
      while bm != 0  do
        if (bm & 1) != 0 then
          result ^= (val & 1)
        end
        val >>= 1
        bm >>= 1
      end
      result 
    end

    def bitWidth(arg,env)
      1
    end

    def typeBitWidth(arg,env)
      bitWidth(arg,env)
    end
  end

  class Std_logic_misc_xnor_reduce
    def eval(arg,env)
      val = arg[0].eval(env)
      bm = arg[0].validBitMask(env)
      result = 0
      while bm != 0  do
        if (bm & 1) != 0 then
          result ^= (val & 1)
        end
        val >>= 1
        bm >>= 1
      end
      result == 0 ? 1 : 0 
    end

    def bitWidth(arg,env)
      1
    end

    def typeBitWidth(arg,env)
      bitWidth(arg,env)
    end
  end

  class Math_real_ceil
    def eval(arg,env)
      arg[0].eval(env).ceil.to_i
    end

    def bitWidth(arg,env)
      64
    end

    def typeBitWidth(arg,env)
      :real
    end
  end

  class Math_real_log2
    def eval(arg,env)
      Math.log2(arg[0].eval(env))
    end

    def bitWidth(arg,env)
      64
    end

    def typeBitWidth(arg,env)
      :real
    end
  end

  class VhdlBuiltInPackage

    def self.setup

      # Register built-in types and functions
      buitin_package_functions = {
        "standard" => {
          :type => {
            "bit"                   => VhdlBit,
            "bit_vector"            => VhdlBitVector,
            "integer"               => VhdlIntegerClass,
            "natural"               => VhdlIntegerClass,
            "positive"              => VhdlIntegerClass,
            "character"             => VhdlBaseClass,
            "string"                => VhdlBaseClass,
            "real"                  => VhdlBaseClass,
            "time"                  => VhdlBaseClass,
            "delay_length"          => VhdlBaseClass,
            "file_open_kind"        => VhdlBaseClass,
            "file_open_status"      => VhdlBaseClass
          },
          :enum => {
            "boolean"         => [ "false", "true"],
            "severity_level"  => ["none", "warning", "error", "failure"]
          },
          :function => {
            "integer"               => Type_convertion_to_integer,
            "natural"               => Type_convertion_to_integer,
            "positive"              => Type_convertion_to_integer,
            "bit"                   => Type_convertion,
            "bit_vector"            => Type_convertion,
            "real"                  => Type_convertion_to_real,
          }
        },
        "textio" => {
          :type => {
            "line"                  => VhdlBaseClass,
            "text"                  => VhdlBaseClass,
            "width"                 => VhdlIntegerClass,
            "input"                 => VhdlBaseClass,
            "output"                => VhdlBaseClass
          },
          :enum => {
            "side"                  => ["right", "left"]
          },
          :function => {
            #"endline"               => 
          }
        },
        "numeric_std" => {
          :type => {
            "signed"                => VhdlStdLogicVector,
            "unsigned"              => VhdlStdLogicVector,
          },
          :function => {
            "shift_left"            => Std_logic_arith_shl,
            "shift_right"           => Std_logic_arith_shr,
            "rotate_left"           => Numeric_std_Rotate_Left,
            "rotate_right"          => Numeric_std_Rotate_Right,
            "resize"                => Numeric_std_Resize,
            "to_integer"            => Std_logic_1164_to_stdlogicvector,
            "to_unsigned"           => Std_logic_1164_to_stdlogicvector,
            "to_signed"             => Std_logic_1164_to_stdlogicvector,
            "to_StdLoigcVector"     => Std_logic_1164_to_stdlogicvector,

            "signed"                => Std_logic_arith_signed,
            "unsigned"              => Std_logic_arith_unsigned,
          },
        },
        "numeric_bit" => {
          :function => {
            "shift_left"            => Std_logic_arith_shl,
            "shift_right"           => Std_logic_arith_shr,
            "rotate_left"           => Numeric_std_Rotate_Left,
            "rotate_right"          => Numeric_std_Rotate_Right,
            "resize"                => Numeric_std_Resize,
            "to_integer"            => Std_logic_1164_to_stdlogicvector,
            "to_unsigned"           => Std_logic_1164_to_stdlogicvector,
            "to_signed"             => Std_logic_1164_to_stdlogicvector,
            "rising_edge"           => Std_logic_1164_rising_edge,
            "falling_edge"          => Std_logic_1164_falling_edge
          },
        },
        "math_real" => {
          :function => {
            "ceil"                  => Math_real_ceil,
            "log2"                  => Math_real_log2
          }
        },
        "std_logic_1164" => {
          :type => {
            "std_logic"             => VhdlStdLogic,
            "std_logic_vector"      => VhdlStdLogicVector,
            "std_ulogic"            => VhdlStdLogic,
            "std_ulogic_vector"     => VhdlStdLogicVector
          },
          :function => {
            "to_Bit"                => Std_logic_1164_to_stdlogicvector,
            "to_BitVector"          => Std_logic_1164_to_stdlogicvector,
            "to_StdULogic"          => Std_logic_1164_to_stdlogicvector,
            "to_StdLoigcVector"     => Std_logic_1164_to_stdlogicvector,
            "to_StdULoigcVector"    => Std_logic_1164_to_stdlogicvector,
            "rising_edge"           => Std_logic_1164_rising_edge,
            "falling_edge"          => Std_logic_1164_falling_edge,
            "std_logic"             => Type_convertion,
            "std_logic_vector"      => Type_convertion,
            "std_ulogic"            => Type_convertion,
            "std_ulogic_vector"     => Type_convertion
          },
        },
        "std_logic_textio" => {
        },
        "std_logic_arith" => {
          :type => {
            "signed"                => VhdlStdLogicVector,
            "unsigned"              => VhdlStdLogicVector,
          },
          :function => {
            "conv_integer"          => Std_logic_arith_conv_integer,
            "conv_unsigned"         => Std_logic_arith_conv_integer,
            "conv_signed"           => Std_logic_arith_conv_integer,
            "conv_std_logic_vector" => Std_logic_1164_std_logic_vector,
            "shl"                   => Std_logic_arith_shl,
            "shr"                   => Std_logic_arith_shr,
            "signed"                => Std_logic_arith_signed,
            "unsigned"              => Std_logic_arith_unsigned,
            "ext"                   => Std_logic_arith_ext,
            "sxt"                   => Std_logic_arith_sxt
          },
        },
        "std_logic_signed" => {
          :function => {
            "shl"                   => Std_logic_arith_shl,
            "shr"                   => Std_logic_arith_shr,
            "conv_integer"          => Std_logic_arith_conv_integer,
          },
        },
        "std_logic_unsigned" => {
          :function => {
            "shl"                   => Std_logic_arith_shl,
            "shr"                   => Std_logic_arith_shr,
            "conv_integer"          => Std_logic_arith_conv_integer,
          },
        },
        "std_logic_misc" => {
          :function => {
              "or_reduce"           => Std_logic_misc_or_reduce,
              "nor_reduce"          => Std_logic_misc_nor_reduce,
              "and_reduce"          => Std_logic_misc_and_reduce,
              "nand_reduce"         => Std_logic_misc_nand_reduce,
              "xor_reduce"          => Std_logic_misc_xor_reduce,
              "xnor_reduce"         => Std_logic_misc_xnor_reduce
          },
        },
  #     "vcomponents" => { # Xilinx UNISIM.VCOMPONENTS
  #     }
      }

      buitin_package_functions.each do |package_name, package_content|
        package = VhdlPackage.new(package_name)

        # Built-in primitive variable types

        if type_hash = package_content[:type] then
          type_hash.each do |type_name, type_class|
            package.addBuiltInType(type_class.new(type_name))
          end
        end

        # Enum types
        if enum_hash = package_content[:enum] then
          enum_hash.each do |type_name, value_list|
            enum_type = VhdlType.new(type_name)
            enum_list = VhdlEnumType.new
            value_list.each{|value| enum_list.add(VhdlToken.new(value))}
            enum_type.add(enum_list)
            package.add(enum_type)
          end
        end

        # Register functions (all looked up in lowercase)
        if function_hash = package_content[:function] then
          function_hash.each do |function_name, function_class|
            function_object = function_class.new
            func  = BuiltInFunction.new(function_name.downcase)
            func.setFunc(function_object)
            package.add(func)
          end
        end
      end
    end
  end

  VhdlBuiltInPackage.setup
end
