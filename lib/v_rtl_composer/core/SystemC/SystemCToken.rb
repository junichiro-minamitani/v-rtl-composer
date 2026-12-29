# Copyright (c) 2017-2026 Junichiro Minamitani
# Supported by Verification Technology Inc.

module VRtlComposer
  class SystemCToken

    @@Separator = /("[^"]*"|\/\*|\*\/|0[bB]['0-1]+|0[xX]['0-9a-fA-F]+|0['0-7]+|([1-9][0-9']*|0)\.['0-9]+([eE][-+]?[0-9]+)?|[1-9]['0-9]*|0|\$?[_a-zA-Z][_a-zA-Z0-9]*|\\\S+|<{1,2}|>{1,2}|\S)|\s/

    @@Keywords = {
          "int"       => true, "long"      => true, "short"    => true, 
          "signed"    => true, "unsigned"  => true, 
          "bool"      => true, "true"      => true, "false"    => true, 

          "sc_in_clk" => true, "sc_in"     => true, "sc_out"    => true, "sc_inout"  => true,

          "sc_int"    => true, "sc_uint"   => true, "sc_bigint" => true, "sc_biguint"=> true,
          "sc_bit"    => true, "sc_bv"     => true, "sc_logic"  => true, "sc_lv"     => true,

          "SC_MODULE" => true, 
          "template"  => true, 
    }

    @@Operators = {
      "!"  => :unary_op,     "~"  =>  :unary_op,
      "*"  => :muldiv,       "/"  =>  :muldiv,       "%"   => :muldiv,
      "+"  => :addsub,       "-"  =>  :addsub,
      "<<" => :shift,        ">>" =>  :shift,
      "<"  => :comp,         ">"  =>  :comp,        "<=" => :comp,         ">="  => :comp,
      "==" => :equal,        "!=" =>  :equal,
      "&"  => :bitwise_and,
      "^"  => :bitwise_xor,
      "|"  => :bitwise_or, 
      "&&" => :logical_and,
      "||" => :logical_or,   
    }

    @@Operators2 = {
      "+" => :unary_op,     "-" => :unary_op,   
      "<" => :"<",          ">" => :">",            "<=" => :comp2,         ">="  => :comp2,
      "<<" => :shift_left,  ">>" =>  :shift_right,
    }


    def self.separator
      @@Separator
    end


    def initialize(s)
      return self unless s

      @text = s
      @type = nil
      @type2 = nil

      if r = /^"([^"]*)"$/.match(s) then
        @type = :string
        @value = r[1]
      elsif r = /^0[bB](['0-1]+)$/.match(s) then
        @type = :number
        v = r[3].gsub("'","")
        @value = v.to_i(2)
        @mask = v.gsub(/[0-1]/,"1").to_i(2)
        @width = v.length
      elsif r = /^0(['0-7]+)$/.match(s) then
        @type = :number
        v = r[1].gsub("_","")
        @value = v.to_i(8)
        @mask = v.gsub(/[0-7]/,"7").to_i(8)
        @width = v.length*3
      elsif r = /^0[xX](['0-9a-fA-F]+)$/.match(s) then
        @type = :number
        v = r[1].gsub("'","")
        @value = v.to_i(16)
        @mask = v.gsub(/[0-9a-fA-F]/,"f").to_i(16)
        @width = v.length*4
      elsif /^([1-9][0-9']*|0)+\.['0-9]+([eE][-+]?[0-9]+)?$/ =~ s then
        @type = :number
        @width = 32
        @sign = true
        @value = s.gsub("'","").to_f
        @mask = 0xffffffff
      elsif /^([1-9][0-9']*|0)$/ =~ s then
        @type = :number
        @width = 32
        @sign = true
        @value = s.gsub("'","").to_i(10)
        @mask = 0xffffffff
      elsif /^\$?[_a-zA-Z][_a-zA-Z0-9$]*$/ =~ s then
        if @@Keywords[s] then
          @type = s.intern
          @value = s.intern
        else
          @type = :identifier
          @value = s
        end
      elsif /^\\\S+$/ =~ s then
        @type = :identifier
        @value = s
      else
        @type = @@Operators[s]
        @type2 = @@Operators2[s]
        @value = s.intern
        if !@type then
            @type = @value
        end
      end
    end

    def match?(expected)
      return @type == expected || @type2 == expected
    end

    def type
      @type
    end

    def type2
      @type2
    end

    def text
      @text
    end

    def value
      @value
    end

    def width
      @width
    end

    def sign
      @sign
    end

    def mask
      @mask
    end

    def to_s
      "#<VerilogToken: text='#{@text}' type=#{@type} #{@type2}  value=#{@value}>"
    end

    def to_VerilogToken
      if r = /^0B(['01]+)$/i.match(@text) then
        @text = "#{@width}'b#{r[1].gsub("'","_")}"

      elsif r = /^0(['0-7]+)$/.match(@text) then
        @text = "#{@width}'o#{r[1].gsub("'","_")}"

      elsif r = /^0X"([_0-9A-F]+)"$/i.match(@text) then
        @text = "#{@width}'h#{r[1].gsub("'","_")}"
      end
      VerilogToken.new(nil).setAttribute(self)
    end

  end
end
