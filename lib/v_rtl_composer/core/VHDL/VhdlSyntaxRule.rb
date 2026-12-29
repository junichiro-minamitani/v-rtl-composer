# Copyright (c) 2017-2026 Junichiro Minamitani
# Supported by Verification Technology Inc.

## VHDL syntax parser
##
## Supports only entity declarations and directly creates VerilogModule objects.
## Creates VerilogModule objects with ports only and no internal body (VHDL object generation is not yet supported).
## Grammar rules only for architecture and configuration; object generation is not supported (neither Verilog nor VHDL objects).

module VRtlComposer
  class VhdlSyntaxRule < SyntaxRuleBase

    def initialize
      init_variables
      init_common
      init_expression

      init_entity
      init_architecture
      init_configuration
      init_vhdl_top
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

    def downcase
      @stack.push(@stack.pop.downcase)
    end

    def upcase
      @stack.push(@stack.pop.upcase)
    end


    def print_stack(msg=nil)
      msg = " #{msg} " if msg
      puts "*****************#{msg}*****************"
      #stack().each {|s| puts s; puts "-----------------------"}
      stack().each {|s| 
        if s.is_a?(VerilogObject) then 
          vhd = s.to_vhdl
          if vhd.is_a?(Array) then
            vhd.each{|v| puts v} 
          else
            puts vhd
          end
        else 
          puts s 
        end
        puts "-----------------------"
      }
    end


  ################ Common definitions ###################

    def init_common
      @Identifier = Match.new(:identifier){push}
      @Number = Match.new(:number){push;radd(NumberConstant.new)}
      @Period = Match.new(:".")
      @Comma = Match.new(:",")
      @Colon = Match.new(:":")
      @SemiColon = Match.new(:";")
      @LeftParen = Match.new(:"(")
      @RightParen = Match.new(:")")
    end

  ################ Library/Use ###################

    def saveLibrary(s)
      @libraryList ||= []
      @libraryList.push(s)
    end

    def addLibrary
      if @libraryList then
        @libraryList.each {|lib| add(lib)}
      end
    end

  ################ VHDL mode flag configuration ################

    def setVhdlMode
      @stack.last.setVhdlMode
    end


  ################ Expression parsing ###################

    ## Convert bit concatenation

    def push_addsubconcat_operator
      if token.value == :"&" then # Concatenation
        radd(BitConcatenation.new)
      else # +, -
        radd(BinaryOp.new(token))
      end
    end

    ## Variable references (LHS/RHS), array references (LHS/RHS), function calls, and procedure calls

    def set_module_name(ident)
      @module_name = ident.value
    end

    class VariableReferenceObject < VerilogObject
      def parent_module(e)
        @parent_module_name = e
        self
      end

      def addIdentifier(e)
        if !@name then
          super
        elsif !@package_name then
          @package_name = e.value
        elsif !@library_name then
          @library_name = e.value
        end
      end

      def addVhdlMember(e)
        @record_member_list ||= []
        @record_member_list << e
      end

      def addBitSelector(e)
        @bit_range_selector_list ||= []
        @bit_range_selector_list << e
      end

      def addVhdlArgumentMap(e)
        @argument_map_list ||= []
        @argument_map_list << e
      end

      def addExpression(e)
        if e.is_a?(VhdlMember) then
          addVhdlMember(e)
        else
          @element_selector_list ||= []
          @element_selector_list << e
        end
      end

      def to_str(list)
        list && "[#{list.map{|e| e.to_s}.join(',')}]" || "nil"
      end

      def to_vhdl
        "VariableReferenecObject: #{@name}, member=#{to_str(@record_member_list)}, bit_range=#{to_str(@argument_map_list)}, argmap=#{to_str(@argument_map_list)}, element_sel=#{to_str(@element_selector_list)}"
      end

      def syntaxError(msg=nil)
        if msg then
          msg = "#{msg} near '#{@name}' at line #{sourceLineNumber} of file '#{sourceFileName}'"
        else
          msg = "Syntax error near '#{@name}' at line #{sourceLineNumber} of file '#{sourceFileName}'"
        end
        raise VerilogSyntaxError.new(msg)
      end

      def to_variable_ref
        vardef = nil
        if @parent_module_name && ((vmod = VerilogModule.find(@parent_module_name)) || (vmod = VhdlPackage.find(@parent_module_name))) then
          vardef = vmod.findVariableByName(@name)
          vardef = vmod.findVariableByName(@name.downcase) unless vardef
        end

        if vardef.is_a?(FunctionBlock) || @argument_map_list || !vardef.is_a?(VariableDeclaration) && @element_selector_list && @element_selector_list.length > 1 then
          syntaxError("Function cannot have record member and bit selector,") if @record_member_list || @bit_range_selector_list
          obj = FunctionCall.new(@name)
          obj.addLibraryName(@library_name) if @library_name
          obj.addPackageName(@package_name) if @package_name
          if @argument_map_list then
            @argument_map_list.each{|arg| obj.add(arg)}
          elsif @element_selector_list then
            @element_selector_list.each{|arg| obj.add(arg)}
          else
            #syntaxError("Variable and function may have same name,")
            # TODO: Assume this case is a variable name
            obj = VariableReference.new(@name)
          end
          obj.setSourceFileName(sourceFileName)
          obj.setSourceLineNumber(sourceLineNumber)
          return obj
  #     elsif vardef.nil?
  #               Error checking is difficult because arguments and local variables inside functions/procedures cannot be looked up
  #				raise VhdlImplementationError.new("declaration is not found : #{@name}, used at line #{sourceLineNumber} in file '#{sourceFileName}'")
        else
          obj = VariableReference.new(@name)
          obj.addLibraryName(@library_name) if @library_name
          obj.addPackageName(@package_name) if @package_name
          @record_member_list.each{|member| obj.add(member)} if @record_member_list
          @element_selector_list.each{|selector| obj.add(ElementSelector.new(selector))} if @element_selector_list
          @bit_range_selector_list.each{|selector| obj.add(selector)} if @bit_range_selector_list
          obj.setSourceFileName(sourceFileName)
          obj.setSourceLineNumber(sourceLineNumber)
          return obj
        end
      end

      def to_procedure_call
        syntaxError("procedure call cannot have record member or bit selector,") if @record_member_list || @bit_range_selector_list
        obj = TaskCall.new(@name)
        obj.addLibraryName(@library_name) if @library_name
        obj.addPackageName(@package_name) if @package_name
        if @argument_map_list then
          @argument_map_list.each{|arg| obj.add(arg)}
        elsif @element_selector_list then
          @element_selector_list.each{|arg| obj.add(arg)}
        else
          syntaxError("procedure call must have argument,")
        end
        obj.setSourceFileName(sourceFileName)
        obj.setSourceLineNumber(sourceLineNumber)
        return obj
      end

      def to_lhs_variable
        syntaxError if @argument_map_list
        obj = LhsVariable.new(@name)
        obj.addLibraryName(@library_name) if @library_name
        obj.addPackageName(@package_name) if @package_name
        @record_member_list.each{|member| obj.add(member)} if @record_member_list
        @element_selector_list.each{|selector| obj.add(LhsElementSelector.new(selector))} if @element_selector_list
        @bit_range_selector_list.each{|selector| obj.add(selector.copyTo(LhsBitSelector.new))} if @bit_range_selector_list
        obj.setSourceFileName(sourceFileName)
        obj.setSourceLineNumber(sourceLineNumber)
        return obj
      end

    end

    def variable_ref_name
      push(VariableReferenceObject.new(pop).parent_module(@module_name))
    end

    def member_of_record
      radd(VhdlMember.new)
      add
    end

    # (expression to expression)  or (expression downto expression)
    def bit_range_definition
      second_expr = pop
      if @stack.last == :to || @stack.last == :downto then
        direction = pop
        first_expr = pop
        add(BitSelector.new(first_expr, direction, second_expr))
      else
        add(BitSelector.new(second_expr))
      end
    end

    # (identifier => expression)
    def subprogram_argument_map
      argument_expr = pop
      argument_name = pop
      unless argument_name.is_a?(VariableReference) then
        syntaxError("argument name")
      end
      add(VhdlArgumentMap.new(argument_name.name, argument_expr))
    end

    # 1-bit select, expression'range, function call, or procedure call
    def variable_element_selector
      element_selector = pop
      if element_selector.is_a?(VhdlAttribute) && (element_selector.name == "range" || element_selector.name == "reverse_range") then
        add(BitSelector.new(element_selector))
      else
        add(element_selector)
      end
    end


    def push_lhs_variable
      push(pop.to_lhs_variable)
    end

    def push_procedure_call
      push(pop.to_procedure_call)
    end

    def push_variable_ref
      push(pop.to_variable_ref)
    end

    def variable_reference

      bit_range_selector = If.new(@LeftParen, @Expression, If.new(Any.new(Match.new(:to){push(:to)}, Match.new(:downto){push(:downto)}), @Expression),  @RightParen){bit_range_definition}

      rest_of_bit_range = Sequence.new(Any.new(Match.new(:to){push(:to)}, Match.new(:downto){push(:downto)}), @Expression){bit_range_definition}
      rest_of_func_argument  = Sequence.new(Match.new(:"=>"), @Expression, Nop.new{subprogram_argument_map})

      element_selector = Sequence.new(@Expression, Any.new(rest_of_bit_range, rest_of_func_argument, Nop.new{variable_element_selector}))
      element_selector_list  = If.new(@LeftParen, element_selector, While.new(@Comma, element_selector), @RightParen)

  # TODO: If supporting library.package.function_name calls, the first two identifiers must be converted to library name and package name.

      library_package_name  = Sequence.new(@Period, @Identifier){variable_ref_name;radd;radd}

      member_of_record_type = Any.new(@Identifier, Match.new(:all){push(:all)})
      member_or_package_name = Sequence.new(@Period, member_of_record_type, Any.new(library_package_name, Nop.new{tmp=pop; variable_ref_name; push tmp; member_of_record}))

      var_name_and_record_member = Sequence.new(@Identifier, Any.new(member_or_package_name, Nop.new{variable_ref_name}))

      return Sequence.new(var_name_and_record_member, element_selector_list, bit_range_selector)

  #   member_of_record_type = If.new(@Period, Any.new(@Identifier, Match.new(:all){push(:all)}), Nop.new{member_of_record})
  #   return Sequence.new(@Identifier, Nop.new{variable_ref_name}, member_of_record_type, element_selector_list, bit_range_selector)
    end


    def init_expression
      @Expression = Sequence.new

      # Variable name or function name

      @VariableRef = Sequence.new(variable_reference){push_variable_ref}

      # Numeric literal or time literal
      time_unit = Any.new(Match.new(:ms){push(:ms)}, Match.new(:us){push(:us)}, Match.new(:ns){push(:ns)}, Match.new(:ps){push(:ps)}, Match.new(:fs){push(:fs)})
      number    = Sequence.new(@Number, If.new(time_unit, Nop.new{radd(VhdlTime.new);radd}))

      # Variable reference or numeric literal
      expr11 = Any.new(@VariableRef, number)

      # ----------------------------------------------------------------------------------------------
      # Parenthesized elements

      rest_of_bit_range = Sequence.new(Any.new(Match.new(:to){push(:to)}, Match.new(:downto){push(:downto)}){radd(BitSelector.new);radd}, @Expression){add}
      bitUnionElement   = Sequence.new(Match.new(:"=>"){radd(VhdlBitUnionElement.new); add(:"=>")}, @Expression, Nop.new{add})

      expr10  = Any.new(Sequence.new(@Expression, Any.new(bitUnionElement, 
                                                         Sequence.new(rest_of_bit_range, bitUnionElement), 
                                                         Nop.new)), 
                       Sequence.new(Match.new(:others){push(:others)}, bitUnionElement)){add}

      expr9  = Any.new(Sequence.new(@LeftParen, Nop.new{push(VhdlMultipleValues.new)}, expr10, While.new(@Comma, expr10), @RightParen){push(pop.generateObject)}, 
                       expr11)
      # ----------------------------------------------------------------------------------------------
      # Attributes

      attribute_argument = If.new(@LeftParen, @Expression, @RightParen){radd(VhdlAttributeArgument.new);add}
      attribute_name = Any.new(@Identifier, Match.new(:range){push(token)}){add}
      attribute = Sequence.new(Match.new(:"'"){radd(VhdlAttribute.new)}, Any.new(attribute_name, Nop.new))
      expr8 = Sequence.new(expr9, If.new(attribute, attribute_argument))

      # ----------------------------------------------------------------------------------------------
      # Operators
      expr7  = Any.new(RecursiveWhile.new(Match.new(:unary_op){push(UnaryOp.new(token))},               expr8){add}, expr8)
      expr6  = Sequence.new(expr7, While.new(Match.new(:power){radd(BinaryOp.new(token))},              expr7,  Nop.new{add}))
      expr5  = Sequence.new(expr6, While.new(Match.new(:shift_op){radd(BinaryOp.new(token))},           expr6,  Nop.new{add}))
      expr4  = Sequence.new(expr5, While.new(Match.new(:muldiv){radd(BinaryOp.new(token))},             expr5,  Nop.new{add}))
      expr3  = Sequence.new(expr4, While.new(Match.new(:addsubconcat){push_addsubconcat_operator},      expr4,  Nop.new{add}))
      expr2  = Sequence.new(expr3, If.new(Match.new(:comp){radd(BinaryOp.new(token))},                  expr3,  Nop.new{add}))
      expr1  = Sequence.new(expr2, While.new(Match.new(:logic_op){radd(BinaryOp.new(token))},    expr2,  Nop.new{add}))
      expr0  = Sequence.new(expr1, If.new(RecursiveWhile.new([Match.new(:when){push(ConditionalOp.new)},  expr1,  Nop.new{add;radd}, Match.new(:else), expr1], []){add}))

      @Expression.addClauseList(expr0)

      @ExpressionWithoutConditional = expr1
    end

    ################ Helper methods for entity parsing (port/variable declaration object creation) ##################

    def init_var_info_all
      @var_kind = nil
      init_var_info
    end

    def init_var_info
      @var_type = nil
      @var_type_library = nil
      @var_type_package = nil
      @var_bitwidth = nil
      @port_direction = nil
      @value_range = nil
      @default_value_expression = nil
      @varname_list = []
      @type_varname = nil
      @record_entry_list = nil
      @enum_member_list = nil
      @array_range_list = nil
  		@shared_variable = nil
  		@proc_port_kind = nil
    end

    def declar_kind(k)
      @var_kind = k
    end

    def proc_port_kind(k)
      @proc_port_kind = k
    end

    def declar_shared
      @shared_variable = true
    end

    def variable_type
      @var_type = pop
    end

    def variable_type_library
      @var_type_library = pop
    end

    def variable_type_package
      @var_type_package = pop
    end

    def variable_bitwidth
      @var_bitwidth = pop
    end

    def variable_value_range
      @value_range = pop
    end

    def set_dir(d)
      @port_direction = d
    end

    def variable_name
      @varname_list.push(pop)
    end

    def default_expression
      @default_value_expression = pop
    end

    def type_variable_name
      @type_varname = pop
    end

    def push_record_entry
      @record_entry_list ||= []
      @varname_list.each do |varname|
        @record_entry_list.push([varname.value, VhdlTypeName.new(@var_type), @var_bitwidth, @value_range])
      end
      @varname_list = []
      @var_bitwidth = nil
      @value_range = nil
    end

    def enum_member
      @enum_member_list ||= []
      @enum_member_list.push(pop)
    end

    def array_range_definition
      @array_range_list ||= []
      @array_range_list.push(pop)
    end

    def add_declaration
      if @var_kind == :type then
  			varobj = VhdlType.new
  			varobj.add(@type_varname)

  			if @array_range_list then
  				arrayObj = VhdlArrayType.new
  				@array_range_list.each {|range| arrayObj.add(range)}
  				subtype_specifier = VhdlSubTypeSpecifier.new
  				subtype_specifier.add(VhdlTypeName.new(@var_type)) if @var_type
  				subtype_specifier.addLibraryName(@var_type_library) if @var_type_library
  				subtype_specifier.addPackageName(@var_type_package) if @var_type_package
  				subtype_specifier.add(@var_bitwidth) if @var_bitwidth
  				arrayObj.add(subtype_specifier)
  				varobj.add(arrayObj)
  			elsif @record_entry_list then
  				recordObj = VhdlRecordType.new
  				@record_entry_list.each do |itemName, itemType, itemBitWidth, itemValueRange|
  				  record_entry = VhdlRecordEntry.new(itemName)
  				  subtype_specifier = VhdlSubTypeSpecifier.new(itemType, itemBitWidth, itemValueRange)
  				  record_entry.add(subtype_specifier)
  					recordObj.add(record_entry)
  				end
  				varobj.add(recordObj)
  			elsif @enum_member_list then
  				enumObj = VhdlEnumType.new
  				@enum_member_list.each {|item| enumObj.add(item)}
  				varobj.add(enumObj)
  			elsif @value_range
  				rangeObj = VhdlRangeType.new
  				rangeObj.add(@value_range)
  				varobj.add(VhdlTypeName.new(@var_type)) if @var_type
  				varobj.add(@var_bitwidth) if @var_bitwidth
  				varobj.add(rangeObj)
  			end
  			add(varobj)
      elsif @var_kind == :function_return then
        # Because there is no variable name for a function return type
  			varobj = FunctionReturnType.new
        subtype_specifier = VhdlSubTypeSpecifier.new
        subtype_specifier.add(VhdlTypeName.new(@var_type)) if @var_type
  			subtype_specifier.addLibraryName(@var_type_library) if @var_type_library
  			subtype_specifier.addPackageName(@var_type_package) if @var_type_package
        subtype_specifier.add(@var_bitwidth) if @var_bitwidth
        subtype_specifier.add(@value_range) if @value_range
        varobj.add(subtype_specifier)
  			add(varobj)
      else
  			@varname_list.each do |varname|
  				case @var_kind
  				when :generic
  					varobj = ModuleParameter.new
  					#@port_direction = nil
  				when :port
  					varobj = ModulePort.new
  				when :constant
  					#varobj = Parameter.new
  					varobj = VhdlConstant.new
  				when :signal
  					varobj = VhdlSignal.new
  				when :variable
  					varobj = VhdlVariable.new
  				when :subtype
  					varobj = VhdlSubtype.new
  				when :function_port
  					varobj = FunctionPort.new
  				when :procedure_port
  					varobj = TaskPort.new
  				else
  					raise VhdlImplementationError.new("wrong kind=#{@var_kind}")
  				end

  				varobj.add(varname)
  				varobj.add(VhdlSharedVariable.new) if @shared_variable
  				varobj.add(@proc_port_kind) if @proc_port_kind
  				varobj.add(@port_direction) if @port_direction

          subtype_specifier = VhdlSubTypeSpecifier.new
          subtype_specifier.add(VhdlTypeName.new(@var_type)) if @var_type
  			  subtype_specifier.addLibraryName(@var_type_library) if @var_type_library
  			  subtype_specifier.addPackageName(@var_type_package) if @var_type_package
          subtype_specifier.add(@var_bitwidth) if @var_bitwidth
          subtype_specifier.add(@value_range) if @value_range
          varobj.add(subtype_specifier)

  				if @default_value_expression then
            if varobj.is_a?(Parameter) || varobj.is_a?(ModuleParameter) then
              varobj.add(@default_value_expression) 
            else
              const_expr = ExpressionInDeclaration.new(@default_value_expression)
              const_expr.setSourceLineNumber(lineNumber)
              varobj.add(const_expr)
            end
  				end

  # Was this added to prevent an error when setting constants?
  # Registers 0 for constant evaluation when no default expression is present
  #        if @var_kind == :generic && !@default_value_expression then
  #          case @var_type.value.downcase  # Type names are converted to uppercase
  #          when "integer"
  #              varobj.add(NumberConstant.new(0, :integer))
  #
  #          when "string"
  #            # Strings are handled as numeric constants, so do not specify a type
  #              varobj.add(NumberConstant.new(VerilogToken.new("\"\"")))
  #
  #          when "std_loigc", "std_logic_vector"
  #              varobj.add(NumberConstant.new(0, :integer))
  #          end
  #        end

  				add(varobj)
        end
      end
      init_var_info
    end

    ################ Attribute parsing ######################

    def attributeStatement(context)
      attribute_declartion = Sequence.new(@Colon, Nop.new{radd(VhdlAttributeParameterDeclaration.new(context))}, @Identifier){add;add}

      obj_type = Any.new( 
          Match.new(:signal){push(:signal)}, 
          Match.new(:entity){push(:entity)}, 
          Match.new(:architecture){push(:architecture)}, 
          Match.new(:component){push(:component)}){add}

      attribute_tool_directive = Sequence.new(Match.new(:of){radd(VhdlAttributeToolDirective.new(context))}, @Identifier, Nop.new{add}, @Colon, obj_type , Match.new(:is), @Expression){add;add}

      Sequence.new(Match.new(:attribute), @Identifier, Any.new(attribute_declartion, attribute_tool_directive), @SemiColon)
    end

    ################ Entity parsing ######################

    def range_definition(rangeClass, &action)
      direction = Any.new(Match.new(:to){push(:to)}, Match.new(:downto){push(:downto)}){radd(rangeClass.new(pop))}
      direction_and_expression = Sequence.new(direction, @Expression){add}

      specified_range = Sequence.new(Nop.new{pop}, @Expression, direction_and_expression)

      unspecified_range = Sequence.new(Match.new(:"<"), Match.new(:">")){radd(VhdlUnspecifiedRange.new)}
      range_keyword = Sequence.new(Match.new(:range), Any.new(unspecified_range, specified_range))

      single_expression_range = Nop.new{radd(rangeClass.new)}

      Sequence.new(@Expression, Any.new(direction_and_expression, range_keyword, single_expression_range)){action.call if action}
    end


    def value_range
      If.new(Match.new(:range), @Expression, Nop.new{radd(VhdlValueRange.new)}, Any.new(Match.new(:to){add(:to)}, Match.new(:downto){add(:downto)}), @Expression, Nop.new{add; variable_value_range})
    end

    def variable_type_name
      Sequence.new(@Identifier, If.new(@Period, Nop.new{variable_type_library}, @Identifier, @Period, Nop.new{variable_type_package}, @Identifier)){variable_type}
    end

    def init_entity
      # Common to generic and port declarations
      name_list = Sequence.new(@Identifier, Nop.new{variable_name}, While.new(@Comma, @Identifier, Nop.new{variable_name}))
      var_type  = Sequence.new(variable_type_name, If.new(@LeftParen, range_definition(VhdlRangeDefinition), @RightParen){variable_bitwidth})

      # Generic definition
      default_value = If.new(Match.new(:":="), @Expression){default_expression}

      generic_declaration = Sequence.new(name_list, @Colon, If.new(Match.new(:in)){set_dir(:input)}, var_type, value_range, default_value){add_declaration}

      generic_list_declaration = Sequence.new(
                                    Match.new(:generic){declar_kind(:generic)}, @LeftParen, 
                                      generic_declaration, While.new(@SemiColon, generic_declaration), 
                                    @RightParen, @SemiColon)

      # Port definition
      direction        = Any.new(Match.new(:in){set_dir(:input)}, Match.new(:out){set_dir(:output)}, Match.new(:inout){set_dir(:inout)})
      port_declaration = Sequence.new(name_list, @Colon, direction, var_type, value_range, default_value){add_declaration}

      # Port list definition
      port_list_declaration = Sequence.new(
                                Match.new(:port){declar_kind(:port)}, @LeftParen, 
                                  port_declaration, While.new(@SemiColon, port_declaration), 
                                @RightParen, @SemiColon)

      # Interface definition
      @InterfaceDeclaration = Sequence.new(
                                If.new(generic_list_declaration),
                                If.new(port_list_declaration))

      # Entity definition
      @EntityDeclaration = Sequence.new(
                            Match.new(:entity), @Identifier, Match.new(:is){set_module_name(stack.last); radd(VerilogModule.new); setVhdlMode; addLibrary},
                              @InterfaceDeclaration,
                              While.new(attributeStatement(:entity)),
                            Match.new(:end), If.new(Match.new(:entity)), If.new(@Identifier){pop}, @SemiColon){add(VerilogModuleHeaderEnd.new)}
    end

    ################ Architecture parsing #################

    def push_package
      if @module_name then
        pkg = VhdlPackage.find(@module_name) 
        pkg = VhdlPackage.new(@module_name) unless pkg
        push(pkg)
      else
        syntaxError
      end
    end

    def init_architecture
      @ProceduralDeclaration = Any.new

      # -------- declaration common --------------
      name_list   = Sequence.new(@Identifier, Nop.new{variable_name}, While.new(@Comma, @Identifier, Nop.new{variable_name}))
      scalar_type = Sequence.new(variable_type_name, If.new(@LeftParen, range_definition(VhdlRangeDefinition){variable_bitwidth}, @RightParen), value_range)

      variable_name_and_type = Sequence.new(name_list, @Colon, scalar_type)

      # -------- type declaration --------------
      array_range = range_definition(VhdlRangeDefinition){array_range_definition}
      array_type  = Sequence.new(Match.new(:array),  @LeftParen, array_range, While.new(@Comma, array_range), @RightParen, Match.new(:of), scalar_type)
      record_type = Sequence.new(Match.new(:record), While.new(variable_name_and_type, @SemiColon, Nop.new{push_record_entry}), Match.new(:end), If.new(Match.new(:record)), If.new(@Identifier){pop})
      range_type  = value_range
      enum_type   = Sequence.new(@LeftParen, @Identifier,Nop.new{enum_member}, While.new(@Comma, @Identifier,Nop.new{enum_member}), @RightParen)

      type_declaration      = Sequence.new(Match.new(:type), @Identifier, Match.new(:is){type_variable_name}, Any.new(array_type, record_type, enum_type, range_type), @SemiColon){declar_kind(:type);add_declaration}

      subtype_declaration   = Sequence.new(Match.new(:subtype){declar_kind(:subtype)}, @Identifier, Match.new(:is){variable_name}, scalar_type, @SemiColon){add_declaration}

      # --------- variable declaration ----------
      variable_declaration  = Sequence.new(
                                Any.new(Match.new(:variable){declar_kind(:variable)},
                                        Match.new(:constant){declar_kind(:constant)},
                                        Match.new(:signal){declar_kind(:signal)},
                                        Sequence.new(Match.new(:shared){declar_shared}, Match.new(:variable){declar_kind(:variable)})), 
                                variable_name_and_type, If.new(Match.new(:":="), @Expression, Nop.new{default_expression}), @SemiColon){add_declaration}

      # --------- file declaration ----------
      file_declaration = Sequence.new(Match.new(:file), @Identifier, Nop.new{radd(VhdlFileDeclaration.new)}, @Colon, @Identifier, Nop.new{radd(VhdlTypeName.new);add}, While.new(Any.new(Match.new(:open){push("open")}, Sequence.new(@Expression), Match.new(:is){push("is")}){add}), @SemiColon){add}

      # --------- procedural statement ----------
      init_procedural_statement

      # --------- function declaration ----------
      interface_type   = If.new(Any.new(Match.new(:variable){proc_port_kind(VhdlVariable)}, Match.new(:signal){proc_port_kind(VhdlSignal)}, Match.new(:constant){proc_port_kind(VhdlConstant)}))

      function_argument = Sequence.new(interface_type, name_list, @Colon, If.new(Match.new(:in){set_dir(:input)}), scalar_type, If.new(Match.new(:":="), @Expression, Nop.new{default_expression})){add_declaration}

      function_body     = Sequence.new(Match.new(:is),
                                While.new(@ProceduralDeclaration),
                                Match.new(:begin),
                                  @ProceduralStatement,
                                Match.new(:end), If.new(Match.new(:function)), If.new(@Identifier){pop}, @SemiColon){add}

      empty_body = Sequence.new(@SemiColon){add}

      function_declaration  = Sequence.new(
                                Any.new(Match.new(:function){push(FunctionBlock.new)},
                                        Sequence.new(Match.new(:impure), Match.new(:function)){push(FunctionBlock.new(:impure))}, 
                                        Sequence.new(Match.new(:pure),   Match.new(:function)){push(FunctionBlock.new(:pure))}),
                                  @Identifier, Nop.new{add; declar_kind(:function_port)}, 
                                  @LeftParen, function_argument, While.new(@SemiColon, function_argument), @RightParen, 
                                  Match.new(:return){declar_kind(:function_return)}, scalar_type, Nop.new{add_declaration},
                                  Any.new(function_body, empty_body))

      # --------- procedure declaration ----------

      direction        = Any.new(Match.new(:in){set_dir(:input)}, Match.new(:out){set_dir(:output)}, Match.new(:inout){set_dir(:inout)})
      var_type         = Sequence.new(variable_type_name, If.new(@LeftParen, range_definition(VhdlRangeDefinition){variable_bitwidth}, @RightParen))
      #var_type         = Sequence.new(@Identifier, Nop.new{variable_type}, If.new(@LeftParen, range_definition(VhdlRangeDefinition){variable_bitwidth}, @RightParen))
      default_value    = If.new(Match.new(:":="), @Expression, Nop.new{default_expression})
      procedure_port   = Sequence.new(interface_type, name_list, @Colon, direction, var_type, default_value){add_declaration}

      procedure_body     = Sequence.new(Match.new(:is),
                                While.new(@ProceduralDeclaration),
                                Match.new(:begin),
                                  @ProceduralStatement,
                                Match.new(:end), If.new(Match.new(:procedure)), If.new(@Identifier){pop}, @SemiColon){add}

      procedure_declaration  = Sequence.new(
                                Match.new(:procedure){push(TaskBlock.new)},
                                  @Identifier, Nop.new{add; declar_kind(:procedure_port)}, 
                                  @LeftParen, procedure_port, While.new(@SemiColon, procedure_port), @RightParen, Nop.new{add_declaration},
                                  Any.new(procedure_body, empty_body))

      # --------- component declaration ----------
      component_declaration = Sequence.new(Match.new(:component), @Identifier, Nop.new{radd(VhdlComponent.new)}, If.new(Match.new(:is)), 
                                            @InterfaceDeclaration, 
                                            Match.new(:end), If.new(Match.new(:component)), If.new(@Identifier){pop}, @SemiColon){add}

      # --------- configuration specification ----------

      generic_map = Sequence.new(@Identifier, Nop.new{radd(InstanceParameter.new)}, Match.new(:"=>"), @Expression){add;add}
      generic_map_list = Sequence.new(Match.new(:map), @LeftParen, generic_map, While.new(@Comma, generic_map), @RightParen)

      use_entity =  Sequence.new(Match.new(:entity){add(:entity)}, @Identifier, Nop.new{add}, @Period, @Identifier, Nop.new{add}, @LeftParen, @Identifier, Nop.new{add}, @RightParen, 
                                If.new(Match.new(:generic), generic_map_list), @SemiColon)

      use_configuration =   Sequence.new(Match.new(:configuration){add(:configuration)}, @Identifier, Nop.new{add}, @Period ,@Identifier, Nop.new{add}, @SemiColon)

      configuration_specification = Sequence.new(Match.new(:for){push(VhdlConfigurationSpecification.new)}, 
                                                  Any.new(@Identifier, Match.new(:all){push("all")}){add}, @Colon, @Identifier,Nop.new{add},
                                                  Match.new(:use), Any.new(use_entity, use_configuration)){add}

      # --------- declaration ----------
      @ProceduralDeclaration.addClauseList(type_declaration, subtype_declaration, variable_declaration, file_declaration)

      decaration_in_architecture = Any.new(@ProceduralDeclaration, function_declaration, procedure_declaration, component_declaration, configuration_specification ,attributeStatement(:architecture))

      # --------- architecture ----------------
      init_architecure_body_statement

      @Architecture= Sequence.new(
                            Match.new(:architecture), @Identifier, Match.new(:of){radd(VhdlArchitectureName.new);add}, @Identifier, Match.new(:is){set_module_name(pop)},
                              While.new(decaration_in_architecture),
                            Match.new(:begin),
                              While.new(@ArchitectureBodyStatement),
                            Match.new(:end), If.new(Match.new(:architecture)), If.new(@Identifier){pop}, @SemiColon)

      # --------- package ----------------
      package_declaration_items = Any.new(type_declaration, subtype_declaration, variable_declaration, file_declaration, function_declaration, procedure_declaration, component_declaration, attributeStatement(:package))

      @Package = Sequence.new(
                            Match.new(:package), If.new(Match.new(:body)), @Identifier, Match.new(:is){set_module_name(pop); push_package; addLibrary},
                              While.new(package_declaration_items),
                            Match.new(:end), If.new(Match.new(:package)), If.new(Match.new(:body)), If.new(@Identifier){pop}, @SemiColon)
    end

    ######################################################

    def for_variable
      @for_varname = pop

      @for_init_value = nil
      @for_dir = nil
      @for_until_value = nil
      @for_loop_range = nil
    end

    def for_init
      @for_init_value = pop
    end

    def for_dir(d)
      @for_dir = d
    end

    def for_until
      @for_until_value = pop
    end

    def for_range
      @for_loop_range = pop
    end

    def push_proc_for
      if @for_loop_range then
        push(ProcForStatement.new(ProcForLoopRange.new(@for_varname, @for_loop_range)))
      else
        push(ProcForStatement.new(ProcForLoopRange.new(@for_varname, @for_init_value, @for_dir, @for_until_value)))
      end
    end

    #----------------------------------------------


    def init_procedural_statement
      @ProceduralStatement = Sequence.new()
      #--------------------------
      procedure_call   = Sequence.new(@SemiColon){push_procedure_call; add}
      #--------------------------
      after_delay = If.new(Match.new(:after){push(VhdlAssignmentDelay.new)}, @Expression){add;add}
      assign_statement = Sequence.new(Match.new(:assignment){push_lhs_variable; radd(ProceduralAssignment.new(token))} , @Expression, Nop.new{add},  after_delay, @SemiColon){add}
      #--------------------------
      assign_or_proccall = Sequence.new(variable_reference, Any.new(assign_statement, procedure_call))
      #--------------------------
      if_statement = Sequence.new(Match.new(:if),              @Expression, Nop.new{radd(ProcIfStatement.new)},    Match.new(:then){push(ProcBeginBlock.new)}, @ProceduralStatement, Nop.new{add},
                                  While.new(Match.new(:elsif), @Expression, Nop.new{radd(ProcElsIfStatement.new)}, Match.new(:then){push(ProcBeginBlock.new)}, @ProceduralStatement, Nop.new{add;add}),
                                  If.new(Match.new(:else){push(ProcElseStatement.new);push(ProcBeginBlock.new)},  @ProceduralStatement, Nop.new{add;add}),
                                  Match.new(:end), Match.new(:if), @SemiColon){add}
      #--------------------------
      case_cond_dir   = Any.new(Match.new(:to){radd(VhdlRangeDefinition.new);add(:to)}, Match.new(:downto){radd(VhdlRangeDefinition.new);add(:downto)})
      case_cond_expr =  Sequence.new(@Expression, If.new(case_cond_dir, @Expression){add})
      case_condition  = Sequence.new(case_cond_expr, Nop.new{radd(ProcCaseLabelStatement.new)}, While.new(Match.new(:"|"), case_cond_expr, Nop.new{add}))
      case_others     = Match.new(:others){push(ProcCaseDefaultStatement.new)}

      case_statement = Sequence.new(Match.new(:case), @Expression, Match.new(:is){radd(ProcCaseStatement.new)},
                                  While.new(Match.new(:when), Any.new(case_condition, case_others), Match.new(:"=>"), @ProceduralStatement, Nop.new{add}),
                                  Match.new(:end), Match.new(:case), @SemiColon){add}
      #--------------------------
      return_statement = Sequence.new(Match.new(:return), @Expression, @SemiColon){radd(ProcReturnStatement.new); add}
      #--------------------------
      loop_block    = Sequence.new(Match.new(:loop){push(ProcBeginBlock.new)}, @ProceduralStatement, Match.new(:end), If.new(Match.new(:loop))){add}

      for_to        = Sequence.new(Any.new(Match.new(:to){for_dir(:to)}, Match.new(:downto){for_dir(:downto)}){for_init}, @Expression, Nop.new{for_until; push_proc_for})
      loop_count    = Sequence.new(@Expression, Any.new(for_to, Nop.new{for_range; push_proc_for}))

      for_statement = Sequence.new(Match.new(:for), @Identifier, Match.new(:in){for_variable}, loop_count, loop_block, @SemiColon){add}
      #--------------------------
      while_statement = Sequence.new(Match.new(:while), @Expression, Nop.new{radd(ProcWhileStatement.new)}, loop_block, @SemiColon){add}
      #--------------------------
      report_statement = Sequence.new(Match.new(:report){push(VhdlReportStatement.new)}, @Expression, Nop.new{add}, If.new(Match.new(:severity){add(:severity)}, @Identifier){add}, @SemiColon){add}
      assert_statement = Sequence.new(Match.new(:assert){push(VhdlAssertStatement.new)}, @Expression, Nop.new{add}, report_statement){add}
      #--------------------------
      null_statement = Sequence.new(Match.new(:null),@SemiColon){add(VhdlNullStatement.new)}
      exit_statement = Sequence.new(Match.new(:exit){push(VhdlExitStatement.new)}, If.new(@Identifier){add}, If.new(Match.new(:when), @Expression){add}, @SemiColon){add}
      next_statement = Sequence.new(Match.new(:next),@SemiColon){add(VhdlNextStatement.new)}
      wait_statement = Sequence.new(Match.new(:wait),@SemiColon){add(VhdlWaitStatement.new)}
      #--------------------------
      @ProceduralStatement.addClauseList(While.new(Any.new(assign_or_proccall, 
                                                           if_statement, 
                                                           case_statement, 
                                                           for_statement, 
                                                           while_statement, 
                                                           return_statement, 
                                                           assert_statement, 
                                                           report_statement, 
                                                           null_statement, 
                                                           next_statement, 
                                                           exit_statement,
                                                           wait_statement)))
    end


    #######################################################


    def process_statement(label=nil)
      sensitivity_variable = Sequence.new(@VariableRef){radd(SensitivityVariable.new);add}

      Sequence.new(
        Match.new(:process){push(AlwaysBlock.new); if label then radd end}, 
          If.new(@LeftParen, Nop.new{push(SensitivityList.new)}, sensitivity_variable, While.new(@Comma, sensitivity_variable), @RightParen){add}, If.new(Match.new(:is)),
          While.new(@ProceduralDeclaration),
          Match.new(:begin){push(ProcBeginBlock.new)},
            @ProceduralStatement,
          Match.new(:end){add}, If.new(Match.new(:process)), If.new(@Identifier){pop}, @SemiColon){add}
    end

    def module_lib_type(*type)
      @module_lib_type = VhdlModuleLibType.new(type) 
    end

    def add_module_lib_type
      if @module_lib_type then
        add(@module_lib_type)
        @module_lib_type = nil
      end
    end

    def instance_statement
      bit_range = If.new(@LeftParen, range_definition(BitRangeDefinition){add}, @RightParen)
      # The following does not work; why?
      #bit_range = If.new(@LeftParen, range_definition(BitSelector), @RightParen, Nop.new{add})

      map_rest  = Sequence.new(bit_range, Match.new(:"=>"), Any.new(Sequence.new(@Expression,Nop.new{add}), Match.new(:open){add(:open)})){add}
      generic_map = Sequence.new(@Identifier, Nop.new{radd(InstanceParameter.new)}, map_rest)
      port_map    = Sequence.new(@Identifier, Nop.new{radd(InstancePort.new)}, map_rest)

      generic_map_list = Sequence.new(Match.new(:map), @LeftParen, generic_map, While.new(@Comma, generic_map), @RightParen)
      port_map_list    = Sequence.new(Match.new(:map), @LeftParen, port_map, While.new(@Comma, port_map), @RightParen)

      instance_type = Any.new(Match.new(:component){module_lib_type(:component)}, 
                              Sequence.new(Match.new(:entity), @Identifier, @Period){module_lib_type(:entity, pop)})

      Sequence.new(If.new(instance_type), 
                      @Identifier, Nop.new{radd(Instance.new(pop));add_module_lib_type}, 
                      If.new(Match.new(:generic), generic_map_list), 
                      If.new(Match.new(:port), port_map_list), @SemiColon){add}
    end


    def push_generate_block
      @gen_block_name = pop
      if @stack.last.is_a?(VerilogModule) then
  	    push(GenerateBlock.new(@gen_block_name))
      end
    end

    def add_if_generate_block
      if @stack.last.is_a?(GenerateBlock) then
        add
      end
    end

    def push_generate_if
      radd(GenIfStatement.new(@gen_block_name))
      push(GenBeginBlock.new(@gen_block_name))
    end

    def push_generate_for
      if @for_loop_range then
        loop_range = GenForLoopRange.new(@for_varname, @for_loop_range)
      else
        loop_range = GenForLoopRange.new(@for_varname, @for_init_value, @for_dir, @for_until_value)
      end
      push(GenForStatement.new(@gen_block_name, loop_range))
      push(GenBeginBlock.new(@gen_block_name))
    end


    def generate_statement
      generate_block = Sequence.new(Match.new(:generate), If.new(Match.new(:begin)), While.new(@ArchitectureBodyStatement), Match.new(:end), Match.new(:generate))

      generate_if  = Sequence.new(Match.new(:if){push_generate_block},  @Expression, Nop.new{push_generate_if}, generate_block, If.new(@Identifier){pop}, @SemiColon){add;add;add_if_generate_block}

      for_to        = Sequence.new(Any.new(Match.new(:to){for_dir(:to)}, Match.new(:downto){for_dir(:downto)}){for_init}, @Expression, Nop.new{for_until; push_generate_for})
      loop_count    = Sequence.new(@Expression, Any.new(for_to, Nop.new{for_range; push_generate_for}))
      generate_for = Sequence.new(Match.new(:for){push_generate_block}, @Identifier, Match.new(:in){for_variable}, loop_count, generate_block, If.new(@Identifier){pop}, @SemiColon){add;add;add_if_generate_block}

      Any.new(generate_if, generate_for)
    end

    def concurrent_assignment_lshs_variable

      bit_range_selector = If.new(@LeftParen, @Expression, If.new(Any.new(Match.new(:to){push(:to)}, Match.new(:downto){push(:downto)}), @Expression),  @RightParen){bit_range_definition}

      rest_of_bit_range = Sequence.new(Any.new(Match.new(:to){push(:to)}, Match.new(:downto){push(:downto)}), @Expression){bit_range_definition}
      rest_of_func_argument  = Sequence.new(Match.new(:"=>"), @Expression, Nop.new{subprogram_argument_map})

      element_selector = Sequence.new(@Expression, Any.new(rest_of_bit_range, rest_of_func_argument, Nop.new{variable_element_selector}))
      element_selector_list  = If.new(@LeftParen, element_selector, While.new(@Comma, element_selector), @RightParen)

  # TODO: Is handling on the LHS unnecessary?
  #    member_of_record_type = Any.new(@Identifier, Match.new(:all){push(:all)}){member_of_record}
  #    member_list = If.new(@Period, member_of_record_type, While.new(@Period, member_of_record_type))
      member_of_record_type = If.new(@Period, Any.new(@Identifier, Match.new(:all){push(:all)}), Nop.new{member_of_record})

      return Sequence.new(Nop.new{variable_ref_name}, member_of_record_type, element_selector_list, bit_range_selector)
    end


    def init_architecure_body_statement

      @ArchitectureBodyStatement = Any.new

      after_delay = If.new(Match.new(:after), @Expression){radd(VhdlAssignmentDelay.new);add}

      rhs_expression   = Sequence.new(@Expression, Nop.new{radd(ContinuousAssignment.new);radd}, after_delay, @SemiColon){add}

      assign_statement = Sequence.new(Match.new(:assignment){radd(LhsVariable.new)}, rhs_expression)

      lhs_element_range_rest =  If.new(Any.new(Match.new(:to){push(:to)}, Match.new(:downto){push(:downto)}){add}, @Expression){add}

      lhs_element_selector_assign = Sequence.new(@Expression, Nop.new{radd(LhsElementSelector.new)}, lhs_element_range_rest, @RightParen, Nop.new{add}, 
                           While.new(@LeftParen, @Expression, Nop.new{radd(LhsElementSelector.new)}, lhs_element_range_rest, @RightParen, Nop.new{add}),
                                           Match.new(:assignment), rhs_expression)

      lhs_element_record_member_assign   = Sequence.new(@Period, Nop.new{radd(LhsVariable.new)}, @Identifier, Nop.new{radd(VhdlMember.new); add}, 
                                                        While.new(@Period, @Identifier, Nop.new{radd(VhdlMember.new); add}), 
                                                             Any.new(Sequence.new(@LeftParen, lhs_element_selector_assign),
                                                                     Sequence.new(Match.new(:assignment), rhs_expression)))

      #--------------------------

      when_cond_dir   = Any.new(Match.new(:to){radd(VhdlRangeDefinition.new);add(:to)}, Match.new(:downto){radd(VhdlRangeDefinition.new);add(:downto)})
      when_condition =  Sequence.new(@Expression, If.new(when_cond_dir, @Expression){add}){add}
      when_condition_clause = Sequence.new(when_condition, While.new(Match.new(:"|"), when_condition))
      when_others = Match.new(:others){add(:others)}

      when_clause    = Sequence.new(@ExpressionWithoutConditional, 
                              Match.new(:when){radd(VhdlWhenClause.new);push(VhdlWhenClauseCondition.new)}, 
                              Any.new(when_others, when_condition_clause)){add;add}

      with_statement = Sequence.new(Match.new(:with){push(VhdlWithAssignment.new)}, @Expression, Nop.new{add}, Match.new(:select), 
                                    variable_reference, Match.new(:assignment){push_lhs_variable; add}, 
                                    when_clause, While.new(@Comma, when_clause), @SemiColon){add}
      #--------------------------

      @ArchitectureBodyStatement.addClauseList(
                              process_statement, 
                              with_statement, 
                              Sequence.new(@Identifier,
                                      Any.new(
                                              lhs_element_record_member_assign,
                                              Sequence.new(@LeftParen,Nop.new{radd(LhsVariable.new)}, lhs_element_selector_assign),
                                              assign_statement,
                                              Sequence.new(@Colon, Any.new(process_statement(:label), generate_statement, instance_statement )))))
    end


    ################ Configuration parsing #################

    def init_configuration

      generic_map = Sequence.new(@Identifier, Nop.new{radd(InstanceParameter.new)}, Match.new(:"=>"), @Expression){add;add}
      generic_map_list = Sequence.new(Match.new(:map), @LeftParen, generic_map, While.new(@Comma, generic_map), @RightParen)

      use_entity =  Sequence.new(Match.new(:entity){add(:entity)}, @Identifier, Nop.new{add}, @Period, @Identifier, Nop.new{add}, @LeftParen, @Identifier, Nop.new{add}, @RightParen, 
                                If.new(Match.new(:generic), generic_map_list), @SemiColon)

      use_configuration =   Sequence.new(Match.new(:configuration){add(:configuration)}, @Identifier, Nop.new{add}, @Period ,@Identifier, Nop.new{add}, @SemiColon)


      @ConfigurationDeclaration = Sequence.new( Match.new(:configuration){push(VhdlConfigurationDeclaration.new)}, @Identifier, Nop.new{add},
                                                    Match.new(:of), @Identifier, Nop.new{add}, Match.new(:is),
                                                      Match.new(:for), @Identifier, Nop.new{add},
                                                          If.new(Match.new(:for), @Identifier, Nop.new{add}, @Colon, @Identifier, Nop.new{add}, 
                                                                  Match.new(:use), Any.new(use_entity, use_configuration),
                                                              Match.new(:end), Match.new(:for), @SemiColon),
                                                      Match.new(:end), Match.new(:for), @SemiColon,
                                                 Match.new(:end), If.new(Match.new(:configuration)), If.new(@Identifier){pop}, @SemiColon){add}
    end

    ################ Top-level VHDL description ###################

    def init_vhdl_top

      library_statement = Sequence.new(Match.new(:library), @Identifier, Nop.new{radd(VhdlLibrary.new)}, While.new(@Comma, @Identifier, Nop.new{add}), @SemiColon){saveLibrary(pop)}
      use_statement =     Sequence.new(Match.new(:use),     @Identifier, Nop.new{radd(VhdlUse.new)},@Period, @Identifier, Nop.new{add}, @Period, Any.new(@Identifier, Match.new(:all){push("all")}){add}, @SemiColon){saveLibrary(pop)}
      library_section =   While.new(Any.new(library_statement, use_statement))

      description_section = While.new(
                              Any.new(
                                @Package,
                                @EntityDeclaration,
                                @Architecture,
                                @ConfigurationDeclaration))

      @Vhdl_Top = Sequence.new(While.new(Any.new(library_section, description_section)), Match.new(:"end of input file"))

    end

    #####################################

    def parse(type, str, *option)
      begin
        lex = VhdlLex.new(type, str, *option)
        SyntaxRuleBase.setInput(lex)
        getNextToken
        @Vhdl_Top.exec()
      rescue VhdlEOFError
      rescue => e
        # Delete VerilogModule data on error
        @stack.each do |data| 
            if data.is_a?(VerilogModule) then
              VerilogModule.delete(data.name)
            elsif data.is_a?(VhdlPackage) then
              VhdlPackage.delete(data.name)
            end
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
        lex = VhdlLex.new(:string, str)
        SyntaxRuleBase.setInput(lex)
        getNextToken
        @Expression.exec()
      rescue VhdlEOFError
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
