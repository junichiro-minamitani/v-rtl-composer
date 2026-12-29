# Copyright (c) 2017-2026 Junichiro Minamitani
# Supported by Verification Technology Inc.

module VRtlComposer
  class VerilogToken

    @@Separator = /("[^"]*"|\/\*|\*\/|\d*'[sS]?[bB][_0-1?xXzZ]+|\d*'[sS]?[oO][_0-7?xXzZ]+|\d*'[sS]?[dD][_0-9]+|\d*'[sS]?[hH][_0-9a-fA-F?xXzZ]+|'[01xXzZ]|\$?[_a-zA-Z][_a-zA-Z0-9$]*|\\\S+|[0-9]+\.[0-9]+([eE][-+]?[0-9]+)?|[_0-9]+|&&?|\|\|?|^~?|~[&|^]?|<=|>=|<{1,3}|>{1,3}|[!=]==?|\*\*|!!|\+:|-:|\S)|\s/

    @@Keywords = {"always"      => true,  "always_ff" => true,  "always_comb" => true,  "assign"    => true,  "automatic"   => true, 
                  "begin"       => true,  "bit"       => true, 
                  "case"        => true,  "casex"     => true,  "casez"       => true, 
                  "default"     => true,  "defparam"  => true, 
                  "else"        => true,  "end"       => true,  "endcase"     => true,  "endfunction" => true, "endgenerate" => true, "endmodule" => true, "endtask" => true, 
                  "for"         => true,  "function"  => true,  
                  "generate"    => true,  "genvar"    => true,  
                  "if"          => true,  "inout"     => true,  "input"       => true,  "integer"     => true, "initial"     => true, "int" => true,
                  "localparam"  => true,  "logic"     => true,  
                  "module"      => true,  
                  "negedge"     => true,  
                  "or"          => true,  "output"    => true,  
                  "parameter"   => true,  "posedge"   => true,  
                  "reg"         => true,  "return"    => true,  "real"        => true,
                  "signed"      => true,  
                  "task"        => true,  
                  "unsigned"    => true,  
                  "wire"        => true, 
    }

    @@Operators = {
      "!"  => :unary_op,     "~" =>  :unary_op,
      "**" => :power,
      "*"  => :muldiv,       "/" =>  :muldiv,       "%"   => :muldiv,
      "+"  => :addsub,       "-" =>  :addsub,
      "<<" => :shift,        ">>" => :shift,        "<<<" => :shift,        ">>>" => :shift,
      "<"  => :comp,         "<=" => :comp,         ">"   => :comp,         ">="  => :comp,
      "==" => :equal,        "!=" => :equal,        "===" => :equal,        "!==" => :equal,
      "&"  => :bitwise_and,  "~&" => :bitwise_and,
      "^"  => :bitwise_xor,  "~^" => :bitwise_xor,
      "|"  => :bitwise_or,   "~|" => :bitwise_or,
      "&&" => :logical_and,
      "||" => :logical_or,   
      "(*" => :begin_attribute,  "*)" => :end_attribute
    }

    @@Operators2 = {
      "+" => :unary_op,     "-" => :unary_op,   
      "&" => :unary_op,     "|" => :unary_op,     "^" => :unary_op,
      "~&" => :unary_op,    "~|" => :unary_op,    "~^" => :unary_op,
      "<=" => :non_blocking_assignment,   
      "*" => :asterisk
    }


    def self.separator
      @@Separator
    end


    def initialize(s=nil)
      return self unless s

      @text = s
      @type = nil
      @type2 = nil
      @type = nil

      if r = /^"([^"]*)"$/.match(s) then
        @type = :string
        @value = r[1]
      elsif r = /^(\d*)'([sS]?)[bB]([_0-1?xXzZ]+)$/.match(s) then
        @type = :number
        setBitWidth(r[1])
        setSign(r[2])
        v = r[3].gsub("_","")
        @value = v.gsub(/[?xXzZ]/,"0").to_i(2)
        @mask = v.gsub(/[0-1]/,"1").gsub(/[?xXzZ]/,"0").to_i(2)
        changeSign
      elsif r = /^(\d*)'([sS]?)[oO]([_0-7?xXzZ]+)$/.match(s) then
        @type = :number
        setBitWidth(r[1])
        setSign(r[2])
        v = r[3].gsub("_","")
        @value = v.gsub(/[?xXzZ]/,"0").to_i(8)
        @mask = v.gsub(/[0-7]/,"7").gsub(/[?xXzZ]/,"0").to_i(8)
        changeSign
      elsif r = /^(\d*)'([sS]?)[dD]([_0-9]+)$/.match(s) then
        @type = :number
        setBitWidth(r[1])
        setSign(r[2])
        v = r[3].gsub("_","")
        @value = v.to_i(10)
        @mask = 2 ** @width - 1
        changeSign
      elsif r = /^(\d*)'([sS]?)[hH]([_0-9a-fA-F?xXzZ]+)$/.match(s) then
        @type = :number
        setBitWidth(r[1])
        setSign(r[2])
        v = r[3].gsub("_","")
        @value = v.gsub(/[?xXzZ]/,"0").to_i(16)
        @mask = v.gsub(/[0-9a-fA-F]/,"f").gsub(/[?xXzZ]/,"0").to_i(16)
        changeSign
      elsif r = /^'([01xz])$/i.match(s) then
        @type = :number
        @variable_width = true
        v = r[1].gsub("_","")
        @value = v.gsub(/[?xXzZ]/,"0").to_i(2)
        @mask = v.gsub(/[0-1]/,"1").gsub(/[?xXzZ]/,"0").to_i(2)
        changeSign
      elsif /^[_0-9]+\.[_0-9]+([eE][-+]?[0-9]+)?$/ =~ s then
        @type = :number
        @width = 64
        @sign = true
        @value = s.gsub("_","").to_f
        @mask = 0xffffffffffffffff
      elsif /^[_0-9]+$/ =~ s then
        @type = :number
        @width = 32
        @sign = true
        @value = s.gsub("_","").to_i(10)
        @mask = 0xffffffff
        @number_type = :integer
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

    def setBitWidth(s) 
      if /^\d+$/ =~ s then 
        @width = s.to_i
      else
        @width = 32
      end
    end

    def setSign(s)
      if s == "s" || s == "S" then
        @sign = true
      else
        @sign = false
      end
    end

    def changeSign
      if @sign then
        sign_bit_mask = 2 ** (@width - 1)
        if sign_bit_mask & @value != 0 then
          @value = ~@value + 1
          @value = -@value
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

    def number_type
      @number_type
    end

    def to_s
      "#<VerilogToken: text='#{@text}' type=#{@type} #{@type2}  value=#{@value}>"
    end

    def setAttribute(orig)
      @text = orig.text
      @type = orig.type
      @type2 = orig.type2
      @value = orig.value
      @width = orig.width
      @sign = orig.sign
      @mask = orig.mask
      return self
    end

    def setLineNumber(n)
      @line_number = n
    end

    def setFileName(n)
      @file_name = n
    end

    def lineNumber
      @line_number
    end

    def fileName
      @file_name
    end

    def end_of_file
      @text = "end of input file"
      @type = @text.intern
      @type2 = @type
      @value = @text
      @width = nil
      @sign = nil
      @mask = nil
      self
    end

  end
end
