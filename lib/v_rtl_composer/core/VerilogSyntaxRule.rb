# Copyright (c) 2017-2026 Junichiro Minamitani
# Supported by Verification Technology Inc.

module VRtlComposer
  class VerilogSyntaxRule < SyntaxRuleBase

    def initialize
      init_variables
      init_common
      init_expression

      init_attribute
      init_declaration_common
      init_module_definition
      init_module_instance
      init_defparam
      init_continous_assignment
      init_procedural_block
      init_always_block
      init_initial_block
      init_task_definition
      init_function_definition
      init_generate_block
      init_verilog_top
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

  ################ Verilog mode flag ###################

    def setVerilogMode
      @stack.last.setVerilogMode
    end

  ################ Common definitions ###################

    def init_common
      @Identifier = Match.new(:identifier){push}
      @Number = Match.new(:number){push;radd(NumberConstant.new)}
      @String = Match.new(:string){push;radd(NumberConstant.new)}
      @Period = Match.new(:".")
      @Comma = Match.new(:",")
      @Colon = Match.new(:":")
      @SemiColon = Match.new(:";")
      @Equal = Match.new(:"=")
      @LeftParen = Match.new(:"(")
      @RightParen = Match.new(:")")
      @LeftBracket = Match.new(:"[")
      @RightBracket = Match.new(:"]")
      @LeftBrace = Match.new(:"{")
      @RightBrace = Match.new(:"}")
    end

  ################ Expression parsing ###################


    def init_expression
      @Expression = Sequence.new

      @bit_range_separator = Any.new(Match.new(:":"){push}, Match.new(:"+:"){push}, Match.new(:"-:"){push})

      push_variable_ref = Nop.new{push(VariableReference.new(pop))}
      element_selector  = While.new(@LeftBracket, @Expression, Nop.new{radd(ElementSelector.new)}, If.new(@bit_range_separator, Nop.new{add}, @Expression, Nop.new{add}), @RightBracket, Nop.new{add})
      function_argument = Any.new(@RightParen, Sequence.new(@Expression, Nop.new{add}, While.new(@Comma, @Expression, Nop.new{add}), @RightParen))
      function_call     = Sequence.new(@LeftParen, Nop.new{push(FunctionCall.new(pop.name))}, function_argument)

      expr17 = Sequence.new(@Identifier, push_variable_ref, Any.new(element_selector, function_call, Nop.new))
      expr16 = Any.new(expr17, @Number, @String)

      expr15 = Sequence.new(@Expression, If.new(@LeftBrace, Nop.new{radd(RepeatedBitConcatenationElement.new)}, @Expression, Nop.new{add}, @RightBrace))
      expr14 = Sequence.new(expr15, Nop.new{radd(BitConcatenation.new)}, While.new(@Comma, expr15, Nop.new{add}))

      expr13 = Any.new(Sequence.new(@LeftParen, @Expression, @RightParen){radd(Parenthesis.new)},
                       Sequence.new(@LeftBrace, expr14, @RightBrace),
                       expr16)

      expr12 = Any.new(RecursiveWhile.new(Match.new(:unary_op){push(UnaryOp.new(token))},         expr13){add}, expr13)
      expr11 = Sequence.new(expr12, While.new(Match.new(:power){radd(BinaryOp.new(token))},       expr12, Nop.new{add}))
      expr10 = Sequence.new(expr11, While.new(Match.new(:muldiv){radd(BinaryOp.new(token))},      expr11, Nop.new{add}))
      expr9  = Sequence.new(expr10, While.new(Match.new(:addsub){radd(BinaryOp.new(token))},      expr10, Nop.new{add}))
      expr8  = Sequence.new(expr9,  While.new(Match.new(:shift){radd(BinaryOp.new(token))},       expr9,  Nop.new{add}))
      expr7  = Sequence.new(expr8,  While.new(Match.new(:comp){radd(BinaryOp.new(token))},        expr8,  Nop.new{add}))
      expr6  = Sequence.new(expr7,  While.new(Match.new(:equal){radd(BinaryOp.new(token))},       expr7,  Nop.new{add}))
      expr5  = Sequence.new(expr6,  While.new(Match.new(:bitwise_and){radd(BinaryOp.new(token))}, expr6,  Nop.new{add}))
      expr4  = Sequence.new(expr5,  While.new(Match.new(:bitwise_xor){radd(BinaryOp.new(token))}, expr5,  Nop.new{add}))
      expr3  = Sequence.new(expr4,  While.new(Match.new(:bitwise_or){radd(BinaryOp.new(token))},  expr4,  Nop.new{add}))
      expr2  = Sequence.new(expr3,  While.new(Match.new(:logical_and){radd(BinaryOp.new(token))}, expr3,  Nop.new{add}))
      expr1  = Sequence.new(expr2,  While.new(Match.new(:logical_or){radd(BinaryOp.new(token))},  expr2,  Nop.new{add}))
      expr0  = If.new(Match.new(:"?"), Nop.new{radd(ConditionalOp.new)}, @Expression, Nop.new{add}, @Colon, @Expression, Nop.new{add})

      @Expression.addClauseList(expr1, expr0)
    end

    ################ LHS (assignable expression) parsing ###################

    def lhs_expression
      element_selector  = While.new(@LeftBracket, @Expression, Nop.new{radd(LhsElementSelector.new)}, If.new(@bit_range_separator, Nop.new{add}, @Expression, Nop.new{add}), @RightBracket, Nop.new{add})
      lhs_variable      = Sequence.new(@Identifier, Nop.new{radd(LhsVariable.new)}, element_selector)
      lhs_concatenation = Sequence.new(@LeftBrace,  lhs_variable, Nop.new{radd(LhsBitConcatenation.new)}, While.new(@Comma, lhs_variable, Nop.new{add}), @RightBrace)

      return Any.new(lhs_variable, lhs_concatenation)
    end


    ################ PortDeclaration/VariableDeclaration object creation ################

    def init_var_info_all
      init_var_info
      @port_direction = nil
      @param_type = nil
    end

    def init_port_info(dir=nil)
      init_var_info_all
      @port_direction = dir
    end

    def init_param_info(type=nil)
      init_var_info_all
      @param_type = type
    end

    def set_param_context(context=nil)
      @param_context = context
    end

    def init_var_info(type=nil)
      @variable_type = type
      @variable_signed = nil
      @variable_bit_range = nil
    end

    def push_PortDeclaration
      portDecl = PortDeclaration.new(pop)
      portDecl.add(@port_direction) if @port_direction
      portDecl.add(@variable_signed) if @variable_signed
      portDecl.add(@variable_type) if @variable_type
      portDecl.add(@variable_bit_range) if @variable_bit_range
      push(portDecl)
    end

    def push_VariableDeclaration
      name = pop()
      case @variable_type
      when :integer
        varDecObj = IntegerDeclaration.new(name)
      when :int
        varDecObj = IntDeclaration.new(name)
      when :genvar
        varDecObj = GenvarDeclaration.new(name)
      when :reg
        varDecObj = Reg.new(name)
      when :logic
        varDecObj = Logic.new(name)
      when :bit
        varDecObj = Bit.new(name)
      when :wire
        varDecObj = Wire.new(name)
      when :parameter
        varDecObj = Parameter.new(name)
      when :localparam
        varDecObj = LocalParam.new(name)
      end
      varDecObj.add(@variable_signed) if @variable_signed
      varDecObj.add(@variable_bit_range) if @variable_bit_range
      push(varDecObj)
    end

    @@treat_all_parameters_as_arguments = false

    def self.treat_all_parameters_as_arguments(v=true)
      @@treat_all_parameters_as_arguments = v
    end

    def push_parameter
      expression = pop()
      name = pop()
      case @param_type
      when :parameter
        if @param_context == :module_parameter || @@treat_all_parameters_as_arguments then
          param = ModuleParameter.new(name)
        else
          param = Parameter.new(name)
        end
      when :localparam
        param = LocalParam.new(name)
      end
      param.add(@variable_type) if @variable_type
      param.add(@variable_signed) if @variable_signed
      param.add(@variable_bit_range) if @variable_bit_range
      param.add(expression)
      push(param)
    end

    def push_functype
      functype = FunctionReturnType.new
      functype.add(@variable_type) if @variable_type
      functype.add(@variable_signed) if @variable_signed
      functype.add(@variable_bit_range) if @variable_bit_range
      push(functype)
    end

    ################ Attribute parsing ###################

    def init_attribute
      attribute_value      = Any.new(@String, @Number)
      attribute_definition = Sequence.new(@Identifier, Nop.new{radd(Attribute.new)}, If.new(@Equal, attribute_value){add}){attribute}
      @Attribute = Sequence.new(@LeftParen, Match.new(:asterisk), attribute_definition, While.new(@Comma, attribute_definition), Match.new(:asterisk), @RightParen)
    end

    def attribute
      @attribute_list ||= []
      @attribute_list.push(pop)
    end

    def add_attribute
      if @attribute_list then
        @attribute_list.each{|a| add(a)}
        @attribute_list = nil
      end
    end


    ################ Parameter, port, and variable declaration parsing ###################

    def init_declaration_common
      # input/output port definitions
      input     = Match.new(:input){init_port_info(:input)}
      output    = Match.new(:output){init_port_info(:output)}
      inout     = Match.new(:inout){init_port_info(:inout)}
      # Bit width / signedness definitions
      signed    = If.new(Match.new(:signed)){@variable_signed=:signed}
      bit_range = If.new(@LeftBracket, @Expression, Nop.new{radd(BitRangeDefinition.new)}, @Colon, Nop.new{add(:":")}, @Expression, Nop.new{add}, @RightBracket){@variable_bit_range=pop}
      # To support packed arrays, change If to While, add Nop.new{} inside While, and move the trailing block {} there (since the While trailing block only executes upon completion)
      # Type definitions
      real_type    = Match.new(:real){init_var_info(:real)}
      integer_type = Match.new(:integer){init_var_info(:integer)}
      int_type     = Match.new(:int){init_var_info(:int)}
      genvar_type  = Match.new(:genvar){init_var_info(:genvar)}
      reg_type     = Match.new(:reg){init_var_info(:reg)}
      logic_type   = Match.new(:logic){init_var_info(:logic)}
      t_bit_type   = Match.new(:bit){init_var_info(:bit)}
      wire_type    = Match.new(:wire){init_var_info(:wire)}

      # Array definition
      array = If.new(@LeftBracket, @Expression, Nop.new{radd(ArrayDefinition.new)}, @Colon, Nop.new{add(:":")}, @Expression, Nop.new{add}, @RightBracket){add}
      # To support multidimensional arrays, change If to While, add Nop.new{} inside While, and move the trailing block {} there (since the While trailing block only executes upon completion)

      # parameter keyword
      parameter         = Match.new(:parameter){init_param_info(:parameter)}
      local_param       = Match.new(:localparam){init_param_info(:localparam)}
      parameter_keyword = Any.new(parameter, local_param )

      # parameter definition
      parameter_type        = Any.new(integer_type, int_type, t_bit_type, real_type, Sequence.new(signed, bit_range))
      parameter_declaration = Sequence.new(parameter_type, @Identifier, @Equal, @Expression){push_parameter; add}

      # Verilog-2001 style module parameter declaration
      @Parameter_declaration_list = If.new(Match.new(:"#"){set_param_context(:module_parameter)}, @LeftParen, parameter, parameter_declaration, While.new(@Comma, If.new(parameter), parameter_declaration), @RightParen){set_param_context(:parameter)}

      # input/output port definitions
      direction         = Any.new(input, output, inout){set_param_context(:parameter)}
      bit_type          = Sequence.new(Any.new(reg_type, wire_type, logic_type, t_bit_type, Nop.new), signed, bit_range)
      port_name         = Sequence.new(@Identifier){push_PortDeclaration; add_attribute}
      port_variable_and_initialize = Sequence.new(port_name, If.new(@Equal, @Expression){radd(ExpressionInDeclaration.new); add}){add}
      port_declaration  = Sequence.new(direction, Any.new(integer_type, bit_type), port_variable_and_initialize)

      # input/output port list definition (supports both legacy and Verilog-2001 styles)
      port_dec_list_item      = Any.new(@Attribute, port_declaration, port_variable_and_initialize)
      @Port_declaration_list  = If.new(@LeftParen, Nop.new{init_port_info}, If.new(port_dec_list_item, While.new(@Comma, port_dec_list_item)), @RightParen)

      # Delay definition
      delay_value            = Any.new(@Number, @Identifier){pop}
      delay_expression       = Sequence.new(@Expression, Nop.new{pop})
      delay_expression_list  = Sequence.new(delay_expression, If.new(@Colon, delay_expression, @Colon, delay_expression))
      multiple_delay         = Sequence.new(@LeftParen, delay_expression_list, While.new(@Comma, delay_expression_list), @RightParen)
      @Delay                 = If.new(Match.new(:"#"), Any.new(multiple_delay, delay_value))

      # Variable declaration definitions

      expr_in_declartion   = If.new(@Equal, @Expression){radd(ExpressionInDeclaration.new); add}
      variable_name        = Sequence.new(@Identifier, Nop.new{push_VariableDeclaration; add_attribute}, array, expr_in_declartion)

      wire_declaration     = Sequence.new(wire_type, signed, bit_range, @Delay, variable_name)
      reg_declaration      = Sequence.new(reg_type,  signed, bit_range, @Delay, variable_name)
      logic_declaration    = Sequence.new(logic_type,signed, bit_range, @Delay, variable_name)
      bit_declaration      = Sequence.new(t_bit_type,signed, bit_range, @Delay, variable_name)
      integer_declaration  = Sequence.new(Any.new(integer_type, int_type, genvar_type), @Delay, variable_name){add}

      variable_declaration = Any.new(
                              Sequence.new(port_declaration, While.new(@Comma, port_name, Nop.new{add})),
                              Sequence.new(wire_declaration, Any.new(While.new(@Comma, Nop.new{add}, variable_name){add}, Nop.new{add})),
                              Sequence.new(reg_declaration,  Any.new(While.new(@Comma, Nop.new{add}, variable_name){add}, Nop.new{add})),
                              Sequence.new(logic_declaration,Any.new(While.new(@Comma, Nop.new{add}, variable_name){add}, Nop.new{add})),
                              Sequence.new(bit_declaration,  Any.new(While.new(@Comma, Nop.new{add}, variable_name){add}, Nop.new{add})),
                              Sequence.new(integer_declaration, While.new(@Comma, variable_name, Nop.new{add})))


      # Variable declarations inside module / generate blocks
      @Module_Variable_declaration = Sequence.new(
                      Any.new(Sequence.new(parameter_keyword, parameter_declaration, While.new(@Comma, parameter_declaration)),
                              variable_declaration
                      ), @SemiColon)

      # Declarations with attributes
  #   port_declaration_with_attribute = Sequence.new(port_declaration, While.new(@Comma, port_name, Nop.new{add}))
  #   @Declaration_with_Attribute = Sequence.new(While.new(@Attribute), Any.new(port_declaration_with_attribute, variable_declaration))

      # Return type of function definition
      @Func_return_type = Any.new(integer_type, Sequence.new(Nop.new{init_var_info(:wire)}, signed, bit_range)){push_functype; add}

      # Port declarations in task/function definitions (legacy style)
      @Func_port_declaration = Sequence.new(port_declaration, While.new(@Comma, port_name, Nop.new{add}), @SemiColon)

      # Variable declarations in procedural blocks
      @Procedural_Variable_declaration = Sequence.new(
                      Any.new(Sequence.new(parameter_keyword, parameter_declaration, While.new(@Comma, parameter_declaration)),
                              Sequence.new(reg_declaration,      While.new(@Comma, Nop.new{add}, variable_name){add}),
                              Sequence.new(logic_declaration,    While.new(@Comma, Nop.new{add}, variable_name){add}),
                              Sequence.new(integer_declaration,  While.new(@Comma, variable_name, Nop.new{add}))
                      ), @SemiColon)
    end

    ################ Module definition parsing ###################

    def init_module_definition
      @Module_definition = Sequence.new(Match.new(:module), 
                                        @Identifier, 
                                        Nop.new{radd(VerilogModule.new); setVerilogMode; add_attribute; set_param_context(:module_parameter)},
                                        @Parameter_declaration_list, 
                                        @Port_declaration_list, 
                                        @SemiColon){add(VerilogModuleHeaderEnd.new)}
      @Endmodule = Match.new(:endmodule)
    end


    ################ Module instantiation parsing ###################

    def init_module_instance
      new_style_parameter_redefinition = Sequence.new(@Period, @Identifier, Nop.new{radd(InstanceParameter.new)}, @LeftParen, @Expression, Nop.new{add}, @RightParen)
      old_stype_parameter_redefinition = Sequence.new(@Expression){radd(InstanceParameter.new)}
      parameter_redefinition = Any.new(new_style_parameter_redefinition, old_stype_parameter_redefinition){add}
      parameter_assignment = If.new(Match.new(:"#"), @LeftParen, parameter_redefinition, While.new(@Comma, parameter_redefinition), @RightParen)

      connected_net = Any.new(Sequence.new(@Expression){add}, Nop.new)
      port_connection_by_name = Sequence.new(@Period, @Identifier, Nop.new{add}, @LeftParen, connected_net, @RightParen)
      port_connection = Sequence.new(Nop.new{push(InstancePort.new)}, Any.new(port_connection_by_name, connected_net)){add}
      port_connection_list = Sequence.new(@LeftParen, If.new(port_connection, While.new(@Comma, port_connection)), @RightParen)

      @Module_instance = Sequence.new(@Identifier,  Nop.new{push(Instance.new(pop));add_attribute}, parameter_assignment, @Identifier,  Nop.new{add}, port_connection_list, @SemiColon){add}
    end

    ################ defparam statement parsing ###################

    def init_defparam
      hierarchical_parameter_name = Sequence.new(@Identifier, Nop.new{radd(Defparam.new)}, While.new(@Period, @Identifier, Nop.new{add}))
      hierarchical_parameter_redefintion = Sequence.new(hierarchical_parameter_name, @Equal, @Expression, Nop.new{add}){add}
      @Defparam = Sequence.new(Match.new(:defparam), hierarchical_parameter_redefintion,  While.new(@Comma, hierarchical_parameter_redefintion), @SemiColon)
    end

    ################ Continuous assignment (assign) parsing ###################

    def init_continous_assignment
      @Continuous_assignment = Sequence.new(Match.new(:assign), @Delay, lhs_expression, Nop.new{radd(ContinuousAssignment.new)}, @Equal, @Expression, Nop.new{add}, @SemiColon){add}
    end

    ################ Procedural block parsing ###################


    def init_procedural_block
      # Add to enclosing parent
      @Procedural_statement = Any.new{add}

      # Assignment statements
      blocking_assign     = Sequence.new(Match.new(:"="){radd(ProceduralAssignment.new(:"="))},                      @Delay, @Expression){add}
      non_blocking_assign = Sequence.new(Match.new(:non_blocking_assignment){radd(ProceduralAssignment.new(:"<="))}, @Delay, @Expression){add}

      # Task calls
      task_call_argument  = Any.new(@RightParen, Sequence.new(@Expression, Nop.new{add}, While.new(@Comma, @Expression, Nop.new{add}), @RightParen))
      task_call           = Sequence.new(@LeftParen, Nop.new{push(TaskCall.new(pop.name))}, task_call_argument)
      task_call_no_arg    = Nop.new{push(TaskCall.new(pop.name))}

      # Statements starting with a variable name
      assign_statement    = Sequence.new(lhs_expression, Any.new(blocking_assign, non_blocking_assign, task_call, task_call_no_arg), @SemiColon)

      # if, while, for, case statements
      if_statement    = init_if_statement(ProcIfStatement, ProcElseStatement, @Procedural_statement)
      while_statement = init_while_statement(ProcWhileStatement, @Procedural_statement)
      for_statement   = init_for_statement(ProcForStatement, ProcForInitStatement, ProcForCondExpression, ProcForUpdateStatement, ProceduralAssignment, @Procedural_statement)
      case_statement  = init_case_statement(ProcCaseStatement, ProcCaseLabelStatement, ProcCaseDefaultStatement, @Procedural_statement)
      case_with_attribute = Sequence.new(@Attribute, case_statement)

      # begin-end block
      block_statement = Sequence.new(Match.new(:begin){push(ProcBeginBlock.new)}, If.new(@Colon, @Identifier){add}, 
                                     While.new(@Procedural_Variable_declaration), 
                                     While.new(@Procedural_statement), 
                                     Match.new(:end))
      # return statement
      return_statement = Sequence.new(Match.new(:return), @Expression, Nop.new{radd(ProcReturnStatement.new)}, @SemiColon)

      # Empty statement
      empty = Sequence.new(@SemiColon){push(EmptyStatement.new)}

      @Procedural_statement.addClauseList(if_statement, while_statement, for_statement, case_statement, case_with_attribute, block_statement, assign_statement, return_statement, empty)
    end

    ########### if statement parsing ###########

    def init_if_statement(if_class, else_class, statement)
      return Sequence.new(Match.new(:if), @LeftParen, @Expression, Nop.new{radd(if_class.new)}, @RightParen, statement, 
                   If.new(Match.new(:else){push(else_class.new)}, statement){add})
    end

    ########### while statement parsing ###########

    def init_while_statement(while_class, procedural_statement)
      return Sequence.new(Match.new(:while){push(while_class.new)}, @LeftParen, @Expression, Nop.new{add},  @RightParen, procedural_statement)
    end


    ########### for statement parsing ###########

    def init_for_statement(for_class, init_class, cond_class, update_class, assign_class, procedural_statement)
      assign_statement = Sequence.new(@Identifier, Nop.new{radd(LhsVariable.new)}, Match.new(:"="){radd(assign_class.new(token))}, @Expression){add}
      return Sequence.new(Match.new(:for){push(for_class.new)}, 
                          @LeftParen, 
                          assign_statement,  Nop.new{radd(init_class.new);add},   
                          @SemiColon, 
                          @Expression,       Nop.new{radd(cond_class.new);add},  
                          @SemiColon, 
                          assign_statement,  Nop.new{radd(update_class.new);add}, 
                          @RightParen, 
                          procedural_statement)
    end

    ########### case statement parsing ###########

    def init_case_statement(case_class, label_class, default_class, statement)
      case_keyword = Any.new(Match.new(:case){push}, Match.new(:casex){push}, Match.new(:casez){push}){radd(case_class.new)}
      case_label   = Sequence.new(@Expression, Nop.new{radd(label_class.new)}, While.new(@Comma, @Expression, Nop.new{add}), @Colon, statement)
      case_default = Sequence.new(Match.new(:default){push(default_class.new)}, @Colon, statement)
      return Sequence.new(case_keyword, @LeftParen, @Expression, Nop.new{add}, @RightParen, While.new(Any.new(case_label, case_default){add}), Match.new(:endcase))
    end


    ################ always block parsing ###################

    def init_always_block
      sensitivity_edge = Any.new(Match.new(:posedge){push}, Match.new(:negedge){push})
      sensitivity_variable = Sequence.new(@Expression){radd(SensitivityVariable.new)}

      sensitivity_item = Sequence.new(Any.new(sensitivity_variable, Sequence.new(sensitivity_edge, sensitivity_variable){radd})){add}
      sensitivity_item_list = Sequence.new(sensitivity_item, While.new(Any.new(Match.new(:or),@Comma), sensitivity_item))

      asterisk = Match.new(:asterisk){add(:asterisk)}
      sensitivity_list = Sequence.new(Match.new(:"@"){push(SensitivityList.new)}, Any.new(asterisk, Sequence.new(@LeftParen, Any.new(asterisk, sensitivity_item_list), @RightParen))){add}

      @Always_block = Sequence.new(Match.new(:always){push(AlwaysBlock.new)}, sensitivity_list, @Procedural_statement){add}
    end

    ################ initial block parsing ###################

    def init_initial_block
      @Initial_block = Sequence.new(Match.new(:initial){push(InitialBlock.new)}, @Procedural_statement){add}
    end

    ################ function definition ###################

    def init_function_definition
      @Function_definition = Sequence.new(
                              Match.new(:function){push(FunctionBlock.new)},
                              If.new(Match.new(:automatic)){push; add},
                              @Func_return_type,
                              @Identifier, Nop.new{add},
                              @Port_declaration_list,
                              @SemiColon,
                              While.new(@Func_port_declaration),
                              While.new(@Procedural_Variable_declaration),
                              @Procedural_statement,
                              Match.new(:endfunction)){add}
    end

    ################ task definition ###################

    def init_task_definition
      @Task_definition = Sequence.new(
                              Match.new(:task),
                              If.new(Match.new(:automatic)){push; add},
                              @Identifier,
                              Nop.new{radd(TaskBlock.new)},
                              @Port_declaration_list,
                              @SemiColon,
                              While.new(@Func_port_declaration),
                              While.new(@Procedural_Variable_declaration),
                              @Procedural_statement,
                              Match.new(:endtask)){add}
    end

    ################ generate block parsing ###################

    def debug(n)
      print_stack(n)
      #raise VerilogDebugException
    end

    def init_generate_block

      # Add to enclosing parent
      generate_block_statement = Any.new

      # genvar assignment statement
      genvar_assignment   = Sequence.new(lhs_expression, Match.new(:"="){radd(GenerateAssignment.new(:"="))}, @Delay, @Expression, @SemiColon){add}

      # if, case, for statements
      if_statement = init_if_statement(GenIfStatement, GenElseStatement, generate_block_statement)
      case_statement = init_case_statement(GenCaseStatement, GenCaseLabelStatement, GenCaseDefaultStatement, generate_block_statement)
      for_statement = init_for_statement(GenForStatement, GenForInitStatement, GenForCondExpression, GenForUpdateStatement, GenerateAssignment, generate_block_statement)

      # begin-end block
      block_statement = Sequence.new(Match.new(:begin){push(GenBeginBlock.new)}, If.new(@Colon, @Identifier){add}, While.new(generate_block_statement), Match.new(:end))

      # Empty statement
      empty = Sequence.new(@SemiColon){push(EmptyStatement.new)}

      generate_block_statement.addClauseList(
                              @Attribute,
  #                           @Declaration_with_Attribute,
                              @Module_Variable_declaration,
                              @Defparam,
                              @Module_instance,
                              @Continuous_assignment,
                              @Always_block,
                              @Initial_block,
                              @Task_definition,
                              @Function_definition,
                              Any.new(if_statement, for_statement, case_statement, genvar_assignment, block_statement, empty){add})

      @Generate_block = Sequence.new(Match.new(:generate){push(GenerateBlock.new)}, While.new(generate_block_statement), Match.new(:endgenerate)){add}
    end

    ################ Module body definition ###################

    def init_verilog_top
      module_body_items = Any.new(
                                  @Attribute,
  #                               @Declaration_with_Attribute,
                                  @Module_Variable_declaration,
                                  @Defparam,
                                  @Module_instance,
                                  @Continuous_assignment,
                                  @Always_block,
                                  @Initial_block,
                                  @Task_definition,
                                  @Function_definition,
                                  @Generate_block,
                                  @SemiColon)

      module_definition = Sequence.new(@Module_definition, While.new(module_body_items), @Endmodule)

     @Verilog_top = Sequence.new(While.new(Any.new(@Attribute, module_definition)), Match.new(:"end of input file"))

    end

    #####################################

    def parse(type, str, *option)
      begin
        lex = VerilogLex.new(type, str, *option)
        SyntaxRuleBase.setInput(lex)
        getNextToken
        @Verilog_top.exec()
      rescue VerilogEOFError
      rescue => e
        # Delete VerilogModule data on error
        @stack.each do |data| 
            VerilogModule.delete(data.name) if data.is_a?(VerilogModule)
        end
        raise e
      end
      if @stack.length > 1 then
         rval = @stack
       else
         rval = @stack.last
       end
       init_variables
       return rval
    end

    def parseExpression(str)
      begin
        lex = VerilogLex.new(:string, str)
        SyntaxRuleBase.setInput(lex)
        getNextToken
        @Expression.exec()
      rescue VerilogEOFError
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
