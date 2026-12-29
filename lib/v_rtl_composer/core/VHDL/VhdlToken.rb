# Copyright (c) 2017-2026 Junichiro Minamitani
# Supported by Verification Technology Inc.

module VRtlComposer
  class VhdlToken

    @@Separator = /([bxo]?"[^"]*"|'[^']'|[_a-z][_a-z0-9]*|\d\d?#[^#]+#|[0-9]+\.[0-9]+(e[-+]?[0-9]+)?|[_0-9]+|\/=|<=|>=|=>|:=|\*\*|\S)|\s/i

    @@Keywords = { "abs"   => :operator,  "access" => :keyword,  "after" => :keyword,  "alias" => :keyword,  "all" => :keyword,  "and" => :operator, "architecture" => :keyword,  "array" => :keyword,  "assert" => :keyword,  "attribute" => :keyword,  
                   "begin" => :keyword,  "block" => :keyword,  "body" => :keyword,  "buffer" => :keyword,  "bus" => :keyword,  
                   "case"  => :keyword,  "component" => :keyword,  "configuration" => :keyword,  "constant" => :keyword,
                   "disconnect" => :keyword,  "downto" => :keyword,  
                   "else" => :keyword,  "elsif" => :keyword,  "end" => :keyword,  "entity" => :keyword,  "exit" => :keyword,
                   "file" => :keyword,  "for" => :keyword,  "function" => :keyword,   
                   "generate" => :keyword,  "generic" => :keyword,  "guarded" => :keyword,   
                   "if" => :keyword,  "impure" => :keyword,  "in" => :keyword,  "inerital" => :keyword,  "inout" => :keyword,  "is" => :keyword,
                   "label" => :keyword,   "library" => :keyword,   "linkage" => :keyword,   "literal" => :keyword,   "loop" => :keyword,   
                   "map" => :keyword,  "mod" => :operator,   
                   "nand" => :operator,  "new" => :keyword,  "next" => :keyword,  "nor" => :operator,  "not" => :operator,  "null" => :keyword,   
                   "of" => :keyword,  "on" => :keyword,  "open" => :keyword,  "or" => :operator,  "others" => :keyword,   "out" => :keyword,   
                   "package" => :keyword,  "port" => :keyword,   "postponed" => :keyword,   "procedure" => :keyword,   "process" => :keyword,   "pure" => :keyword,   
                   "range" => :keyword,  "record" => :keyword,  "register" => :keyword,  "reject" => :keyword,  "rem" => :operator,  "report" => :keyword,  "return" => :keyword,  "rol" => :operator,    "ror" => :operator,   
                   "select" => :keyword,  "severity" => :keyword,  "shared" => :keyword,  "signal" => :keyword,  "sla" => :operator,  "sll" => :operator,  "sra" => :operator,  "srl" => :operator, "subtype" => :keyword,   
                   "then" => :keyword,  "to" => :keyword,  "transport" => :keyword,  "type" => :keyword,  
                   "unaffected" => :keyword,  "units" => :keyword,  "until" => :keyword,  "use" => :keyword,  
                   "variable" => :keyword, 
                   "wait" => :keyword, "when" => :keyword, "while" => :keyword, "with" => :keyword, 
                   "xnor" => :operator, "xor" => :operator, 

  							   "=>" => :keyword,
  							   "ms" => :keyword, "us" => :keyword, "ns" => :keyword, "ps" => :keyword, "fs" => :keyword,

  #							   "event" => :keyword, "length" => :keyword, "left" => :keyword, "right" => :keyword,
    }

    @@Operators = {
                    # std_logic_1164
  						      "not"  => :unary_op,  
  							    "and"  => :logic_op,     "or"   => :logic_op,    "xor"  => :logic_op, 
  							    "nand" => :logic_op,     "nor" => :logic_op,     "xnor" => :logic_op, 

  							    # std_logic_arith
  							    "abs"  => :unary_op,     
                    "**"   => :power,
  							    "rol"  => :shift_op,     "ror" => :shift_op,     "sla"  => :shift_op,  "sll" => :shift_op,  "sra"  => :shift_op,  "srl"  => :shift_op,  
  							    "*"    => :muldiv,       "/"   => :muldiv,       "mod"  => :muldiv,    "rem"  => :muldiv,  
  							    "+"    => :addsubconcat, "-"   => :addsubconcat, "&"    => :addsubconcat,
  							    "="    => :comp,         "/="  => :comp,         "<"    => :comp,      "<=" => :comp,       ">"    => :comp,       ">="  => :comp,

    }

    @@Operators2 = {
  							    "+" => :unary_op,     "-" => :unary_op,   "<=" => :assignment,   ":=" => :assignment,
    }


    def self.separator
      @@Separator
    end


    def initialize(s=nil)
      return self unless s

      @text = s
      @type = nil
      @type2 = nil
      @number_type = nil

      if r = /^b?"([_01XZ]+)"$/i.match(s) then
        @type  = :number
        @sign = false
        @width = r[1].gsub(/_/,"").length
        @value = r[1].gsub(/_/,"").gsub(/[XZ]/i,"0").to_i(2)
        @mask  = r[1].gsub(/_/,"").gsub(/[0-1]/,"1").gsub(/[XZ]/i,"0").to_i(2)
      elsif r = /^o"([_0-7XZ]+)"$/i.match(s) then
        @type  = :number
        @sign = false
        @width = r[1].gsub(/_/,"").length * 3
        @value = r[1].gsub(/_/,"").gsub(/[XZ]/i,"0").to_i(8)
        @mask  =  r[1].gsub(/_/,"").gsub(/[0-7]/,"7").gsub(/[XZ]/i,"0").to_i(8)
      elsif r = /^x"([_0-9A-FXZ]+)"$/i.match(s) then
        @type  = :number
        @sign = false
        @width = r[1].gsub(/_/,"").length * 4
        @value = r[1].gsub(/_/,"").gsub(/[XZ]/i,"0").to_i(16)
        @mask  = r[1].gsub(/_/,"").gsub(/[0-9A-F]/i,"F").gsub(/[XZ]/i,"0").to_i(16)
      elsif r = /^'(.)'$/i.match(s) then
        @type = :number
        @sign = false
        @value = r[1].gsub(/[XZ]/i,"0").to_i(2)
  	    @width = 1
        @mask  = r[1].gsub(/[01]/,"1").gsub(/[XZ]/i,"0").to_i(2)
      elsif r = /^"([^"]*)"$/i.match(s) then
        @type  = :number
        @sign = false
        @width = r[1].length * 8
        @value = 0
        @text.each_byte {|b| @value = ((@value << 8) | b)}
        @mask  =  r[1].gsub(/./,"FF").to_i(16)
      elsif r = /^(2|8|10|16)#([^#]+)#/i.match(s) then
        base = r[1].to_i
        @type  = :number
        @sign = false
        case base
        when 2
          @width = r[2].gsub(/_/,"").length * 1
          @mask  = r[2].gsub(/_/,"").gsub(/[0-9A-F]/i,"1").gsub(/[XZ]/i,"0").to_i(2)
        when 8
          @width = r[2].gsub(/_/,"").length * 3
          @mask  = r[2].gsub(/_/,"").gsub(/[0-9A-F]/i,"7").gsub(/[XZ]/i,"0").to_i(8)
        when 10
          @width = 32
          @mask =  2 ** 32 - 1
        when 16
          @width = r[2].gsub(/_/,"").length * 4
          @mask  = r[2].gsub(/_/,"").gsub(/[0-9A-F]/i,"F").gsub(/[XZ]/i,"0").to_i(16)
        else
        end
        @value = r[2].gsub(/_/,"").gsub(/[XZ]/i,"0").to_i(base)
      elsif /^[0-9]+\.[0-9]+(e[-+]?[0-9]+)?$/i =~ s then
        @type = :number
        @sign = true
        @value = s.to_f
        bitwidth = 64
        while @value >= 2 ** bitwidth do
          bitwidth = bitwidth * 2
        end
  	    @width = bitwidth
  	    @mask =  2 ** bitwidth - 1
  	    @number_type = :real
      elsif /^[0-9][_0-9]*$/ =~ s then
        @type = :number
        @sign = true
        @value = s.gsub("_","").to_i(10)
        bitwidth = 32
        while @value >= 2 ** bitwidth do
          bitwidth = bitwidth * 2
        end
  	    @width = bitwidth
  	    @mask =  2 ** bitwidth - 1
  	    @number_type = :integer
      elsif /^[_a-z][_a-z0-9$]*$/i =~ s then
        case @@Keywords[s.downcase] 
        when :keyword
          @type = s.downcase.intern
          @value = s.downcase.intern
        when :operator
          @value = s.downcase.intern
          @type = @@Operators[s.downcase] || @value
          @type2 = @@Operators2[s.downcase]
        else
          @type = :identifier
          @value = s
        end
        @sign = false
      else
        @value = s.downcase.intern
        @type = @@Operators[s.downcase] || @value
        @type2 = @@Operators2[s.downcase]
        @sign = false
      end
    end

    def downcase
      @text = @text.downcase
      @value = @value.downcase
      self
    end

    def match?(expected)
      return @type == expected || @type2 == expected || @value == expected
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
      "#<#{self.class.to_s}: text='#{@text}' type=#{@type} #{@type2}  value=#{@value}  line=#{@line_number} file=#{@file_name}>"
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
