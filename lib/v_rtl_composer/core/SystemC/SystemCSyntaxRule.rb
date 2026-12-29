# Copyright (c) 2017-2026 Junichiro Minamitani
# Supported by Verification Technology Inc.

module VRtlComposer
  class SystemCSyntaxRule < SyntaxRuleBase

    def initialize
      init_variables
      init_common
      init_expression

      init_port_declartion
      init_sc_module
    end

    ################################

    def init_variables
      init_var_info_all
      @stack = []
    end

    def token
      @@current_token
    end

    def push(e=nil)
      e ||= token
      @stack.push(e)
    end

    def pop
      @stack.pop
    end

    def add(e=nil)
      e ||= @stack.pop
      if @stack.last then
        @stack.last.add(e)
      else
        @stack.push(e) if e
      end
    end

    def radd(e=nil)
      e ||= @stack.pop
      e.add(@stack.pop)
      @stack.push(e)
    end

    def stack
      @stack
    end

    def print_stack(msg=nil)
      msg = " #{msg} " if msg
      puts "*****************#{msg}*****************"
      stack().each {|s| p s.to_s; puts "-----------------------"}
    end


    def setSystemCMode
      @stack.last.setSystemCMode
    end


  ################ Common definitions ###################

    def init_common
      @Identifier = Match.new(:identifier){push}
      @Number = Match.new(:number){push;radd(NumberConstant.new)}
      @String = Match.new(:string){push;radd(NumberConstant.new)}
      @Comma = Match.new(:",")
      @Colon = Match.new(:":")
      @SemiColon = Match.new(:";")
      @LeftParen = Match.new(:"(")
      @RightParen = Match.new(:")")
      #@LeftBracket = Match.new(:"[")
      #@RightBracket = Match.new(:"]")
      @LeftBrace = Match.new(:"{")
      @RightBrace = Match.new(:"}")
      @LT = Match.new(:"<")
      @GT = Match.new(:">")
    end

  ################ Expression parsing ###################

    def expression_tree(comp_op, shift_op, inner_expression=nil)

      expression = Sequence.new

      # Recurse into self when no inner_expression argument is given
      inner_expression ||= expression

      # Variable or function call
      push_variable_ref = Nop.new{push(VariableReference.new(pop))}

      function_argument = Any.new(@RightParen, Sequence.new(inner_expression, Nop.new{add}, While.new(@Comma, inner_expression, Nop.new{add}), @RightParen))
      function_call     = If.new(@LeftParen, Nop.new{push(FunctionCall.new(pop.name))}, function_argument)

      expr17 = Sequence.new(@Identifier, push_variable_ref, function_call)

      # Number or string literal
      expr16 = Any.new(expr17, @Number, @String)

      # Parentheses
      expr13 = Any.new(Sequence.new(@LeftParen, inner_expression, @RightParen){radd(Parenthesis.new)}, expr16)

      # Operators
      expr12 = Any.new(RecursiveWhile.new(Match.new(:unary_op){push(UnaryOp.new(token))},         expr13){add}, expr13)
      expr11 = Sequence.new(expr12, While.new(Match.new(:power){radd(BinaryOp.new(token))},       expr12, Nop.new{add}))
      expr10 = Sequence.new(expr11, While.new(Match.new(:muldiv){radd(BinaryOp.new(token))},      expr11, Nop.new{add}))
      expr9  = Sequence.new(expr10, While.new(Match.new(:addsub){radd(BinaryOp.new(token))},      expr10, Nop.new{add}))
      expr8  = Sequence.new(expr9,  While.new(Match.new(shift_op){radd(BinaryOp.new(token))},       expr9,  Nop.new{add}))
      expr7  = Sequence.new(expr8,  While.new(Match.new(comp_op){radd(BinaryOp.new(token))},      expr8,  Nop.new{add}))
      expr6  = Sequence.new(expr7,  While.new(Match.new(:equal){radd(BinaryOp.new(token))},       expr7,  Nop.new{add}))
      expr5  = Sequence.new(expr6,  While.new(Match.new(:bitwise_and){radd(BinaryOp.new(token))}, expr6,  Nop.new{add}))
      expr4  = Sequence.new(expr5,  While.new(Match.new(:bitwise_xor){radd(BinaryOp.new(token))}, expr5,  Nop.new{add}))
      expr3  = Sequence.new(expr4,  While.new(Match.new(:bitwise_or){radd(BinaryOp.new(token))},  expr4,  Nop.new{add}))
      expr2  = Sequence.new(expr3,  While.new(Match.new(:logical_and){radd(BinaryOp.new(token))}, expr3,  Nop.new{add}))
      expr1  = Sequence.new(expr2,  While.new(Match.new(:logical_or){radd(BinaryOp.new(token))},  expr2,  Nop.new{add}))
      expr0  = If.new(RecursiveWhile.new([Match.new(:"?"){radd(ConditionalOp.new)}, expr1, Nop.new{add}, @Colon, expr1], []){add})
      expression = Sequence.new(expr1, expr0)

      return expression
    end

    def init_expression
      # Inside parentheses, all relational and shift operators are allowed
      innerExpression = expression_tree(:comp, :shift)
      # Outside parentheses, only <=, >= relational operators and << shift operator are allowed
      @Expression =  expression_tree(:comp2, :shift_left, innerExpression)
    end

    ################ PortDeclaration / VariableDeclaration object creation ################

    def init_var_info_all
      @parameter_list = nil
    end

    def add_parameter(paraName)
      @parameter_list ||= []
      param = ModuleParameter.new(paraName, NumberConstant.new(1, :integer))
      @parameter_list.push(param)
    end

    def add_parameter_list
      if @parameter_list then
        @parameter_list.each {|para| add(para)}
      end
    end

    def set_port_direction(dir)
      @port_direction = dir
      @port_bit_range = nil
      @port_signed = nil
    end

    def set_sign(s)
      if s == :signed then
        @port_signed = :signed
      else
        @port_signed = nil
      end
    end

    def set_bit_width(bitWidth)
      if bitWidth == 1 then
        return
      elsif bitWidth.is_a?(Integer)  then
        left = BinaryOp.new(:"-", NumberConstant.new(bitWidth, :integer), NumberConstant.new(1, :integer))
        @port_bit_range = BitRangeDefinition.new(left, :":", NumberConstant.new(0, :integer))
      elsif bitWidth.is_a?(Expression) then
        left = BinaryOp.new(:"-", bitWidth, NumberConstant.new(1, :integer))
        @port_bit_range = BitRangeDefinition.new(left, :":", NumberConstant.new(0, :integer))
      else
        raise VhdlImplementationError.new("bit width error=#{bitWidth}")
      end
    end

    def push_PortDeclaration
      portDecl = PortDeclaration.new(pop)
      portDecl.add(@port_direction) if @port_direction
      portDecl.add(@port_signed)    if @port_signed
      portDecl.add(@port_bit_range) if @port_bit_range
      push(portDecl)
    end


    ################ Parameter, port, and variable declaration parsing ###################

    def init_port_declartion
      sc_in_clk         = Match.new(:sc_in_clk){set_port_direction(:input)}
      sc_in             = Match.new(:sc_in){set_port_direction(:input)}
      sc_out            = Match.new(:sc_out){set_port_direction(:output)}
      sc_inout          = Match.new(:sc_inout){set_port_direction(:inout)}
      port_type         = Any.new(sc_in, sc_out, sc_inout)

      unsigned          = Match.new(:unsigned){set_sign(:unsigned)}
      sc_bit            = Match.new(:sc_bit){set_bit_width(1)}
      sc_logic          = Match.new(:sc_logic){set_bit_width(1)}
      bool              = Match.new(:bool){set_bit_width(1)}
      char              = Sequence.new(Match.new(:signed), Match.new(:char)){set_sign(:signed); set_bit_width(8)}
      int               = Match.new(:int){set_sign(:signed); set_bit_width(32)}
      short             = Match.new(:short){set_sign(:signed); set_bit_width(16)}
      long              = Match.new(:long){set_sign(:signed); set_bit_width(64)}
      unsigned_type     = Sequence.new(unsigned, Any.new(char,int , short, long)){set_sign(:unsigned)}

      sc_int            = Match.new(:sc_int){set_sign(:signed)}
      sc_uint           = Match.new(:sc_uint){set_sign(:unsigned)}
      sc_bigint         = Match.new(:sc_bigint){set_sign(:signed)}
      sc_biguint        = Match.new(:sc_biguint){set_sign(:unsigned)}
      sc_bv             = Match.new(:sc_bv)
      sc_lv             = Match.new(:sc_lv)

      single_type       = Any.new(sc_bit, sc_logic, bool, char, int, short, long, unsigned_type)
      array_type        = Sequence.new(Any.new(sc_int, sc_uint, sc_bigint, sc_biguint, sc_bv, sc_lv), @LT, @Expression, If.new(@GT)){set_bit_width(pop)}

      signal_type       = Any.new(single_type, array_type)
      port_name         = Sequence.new(@Identifier){push_PortDeclaration; add}
      port_name_list    = Sequence.new(port_name, While.new(@Comma, port_name))
      signal            = Sequence.new(port_type, @LT, signal_type, Any.new(@GT, Match.new(:shift_right)), port_name_list, @SemiColon)
      clock             = Sequence.new(sc_in_clk, port_name_list, @SemiColon)
      @PortDeclartion   = Any.new(clock,signal)

      parameter         = Sequence.new(int, @Identifier){add_parameter(pop)}
      parameter_list    = Sequence.new(parameter, While.new(@Comma, parameter))
      @template         = If.new(Match.new(:template), @LT, parameter_list, @GT)

    end

    ################ Module definition parsing ###################

    def init_sc_module
      sc_module = Sequence.new(
                            @template,
                            Match.new(:SC_MODULE), 
                            @LeftParen,
                            @Identifier, Nop.new{radd(VerilogModule.new);add_parameter_list; setSystemCMode},
                            @RightParen,
                            @LeftBrace,
                            While.new(@PortDeclartion),
                            @RightBrace,
                            @SemiColon){add(VerilogModuleHeaderEnd.new)}

     @SystemC_top = While.new(sc_module)
    end

    #####################################

    def parse(type, str, *option)
      begin
        lex = SystemCLex.new(type, str, *option)
        SyntaxRuleBase.setInput(lex)
        getNextToken
        @SystemC_top.exec()
      rescue SystemCEOFError
      end
      if @stack.length > 1 then
         rval = @stack
       else
         rval = @stack.last
       end
       init_variables
       return rval
    end

  end
end
