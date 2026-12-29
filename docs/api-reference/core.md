# Core API Reference

**English** | [日本語](../ja/api-reference/core.md)

* Copyright (c) 2017-2026 Junichiro Minamitani
* Supported by Verification Technology Inc.

[← Back to Documentation Index](../index.md) | [Operations & Helper API Reference →](./operations.md) | [RTL Compatibility →](../compatibility.md)

## Quick Navigation

[`RtlFile`](#rtlfile) | [`VerilogFile`](#verilogfile) | [`VhdlFile`](#vhdlfile) | [`VerilogLineReader`](#veriloglinereader) | [`VerilogObject`](#verilogobject) | [`VerilogModule`](#verilogmodule) | [`ModulePort`](#moduleport) | [`PortDeclaration`](#portdeclaration) | [`ModuleParameter`](#moduleparameter) | [`Instance`](#instance) | [`InstancePort`](#instanceport) | [`InstanceParameter`](#instanceparameter) | [`IntegerDeclaration`](#integerdeclaration) | [`GenvarDeclaration`](#genvardeclaration) | [`Reg`](#reg) | [`Wire`](#wire) | [`WireExpression`](#wireexpression) | [`Parameter`](#parameter) | [`LocalParam`](#localparam) | [`BitRangeBase`](#bitrangebase) | [`BitRangeDefinition`](#bitrangedefinition) | [`ArrayDefinition`](#arraydefinition) | [`Connection`](#connection) | [`ContinuousAssignment`](#continuousassignment) | [`Expression`](#expression) | [`UnaryOp`](#unaryop) | [`BinaryOp`](#binaryop) | [`ConditionalOp`](#conditionalop) | [`Parenthesis`](#parenthesis) | [`BitConcatenation`](#bitconcatenation) | [`NumberConstant`](#numberconstant) | [`VariableReference`](#variablereference) | [`FunctionCall`](#functioncall) | [`BitSelector`](#bitselector) | [`ElementSelector`](#elementselector) | [`LhsExpression`](#lhsexpression) | [`LhsVariable`](#lhsvariable) | [`LhsBitConcatenation`](#lhsbitconcatenation) | [`LhsBitSelector`](#lhsbitselector) | [`LhsElementSelector`](#lhselementselector)

- [Core File & Class Overview](#core-file--class-overview)

---

> **Namespace**: All core classes and modules documented below are defined under `module VRtlComposer` (e.g., `VRtlComposer::RtlFile`, `VRtlComposer::VerilogModule`). Add `include VRtlComposer` if you want to reference them without the `VRtlComposer::` prefix.

Only methods commonly used are explained; methods used only internally
are not listed.

## RtlFile

This class performs input/output of RTL files. It supports Verilog,
VHDL, and SystemC.

### Static Method

#### set_read_directory_path(dlist=nil)

Specify the directory as an array when loading an RTL file with read().
The default is ["."] .

#### set_write_directory(dir)

Specify the destination directory for Verilog/VHDL file output in
write(). The default is the current directory.

#### set_write_format_verilog

Specify the file format for the automatically generated module name in
Verilog. The default is Verilog.

#### set_write_format_vhdl

Specify the file format of the automatically generated module as VHDL.

#### set_verilog_file_extensions(ext, ext,… )

Set the extension for when only the module name is specified in
read/write. The default is `".v"`, `".sv"`, and `".vp"`. When exporting files, use the
first extension.

#### set_vhdl_file_extensions(ext, ext,… )

Set the extension for when only the module name is specified in
read/write. The default is `".vhd"` and `".vhdl"`. When exporting files, use
the first extension.

#### set_systemc_file_extensions(ext, ext,… )

Set the extension for when only the module name is specified in read.
The default is `".sc"`, `".cpp"`. When exporting files, use the first
extension.

#### read(fileName, *option)

Parse and load Verilog, VHDL, and SystemC files. The argument is the
string of the file name. Determine whether the file name is
Verilog/VHDL/SystemC by the end (extension). The result of loading will
all be VerilogModule objects.

##### Loading options

When loading Verilog files, multiple options can be specified. (In no
particular order)

###### :port_only

Only the module, parameter, and port definitions in the Verilog
description file are parsed and loaded. Other parts are not parsed, so
you can load any description file. Compiler directives such as define
and ifdef are executed. They are the same as read_port_only().

###### :function

Even when :port_only is specified, the function definition
(function~endfunction) description is loaded. Specified when a
function is used in the expression for calculating the bit width of the
port definition.

###### :all_parameter

Even when :port_only is specified, all parameter and localparam
statements except those defined as module arguments are read. Used
when loading localparam referenced within function definitions, etc.

###### :variable

Even when `:port_only` is specified, the variable definition (reg,
wire, integer) description is loaded. Used for loading declarations of
variables referenced within function definitions, for example.

The options when importing VHDL files are as follows.

###### :port_only

Only the entity definitions in the VHDL description file are parsed and
loaded. Same as read_port_only().

###### :entity_only

Only the entity definitions in the VHDL description file are parsed and
loaded. Same as read_port_only().

#### read_port_only(fileName, *option)

Only the port portions of Verilog, VHDL, and SystemC description
files are parsed and loaded.

#### write(moduleName, fileName=nil)

Outputs the specified module to an RTL file. If the file name is
omitted, it will be the module name + extension. Output will be in the
same format as when loaded (Verilog, VHDL). For automatically generated
modules, the format specified by set_write_format_* (Verilog, VHDL)
will be used.

#### read_hierarchically(moduleName, hierLevel)

> **Note**: Currently disabled (commented out) in this version.

After loading the specified module, the modules used internally are also
loaded hierarchically (loading the entire description with the specified
module at the top).

Internal details are read only down to the hierarchy depth specified by
the `hierLevel` argument. If `hierLevel=1` is specified, full internal
data is read only for the top hierarchy level, and only port
information is read for the second hierarchy level.

#### read_all(moduleName, hierLevel)

> **Note**: Currently disabled (commented out) in this version.

Same as `read_hierarchically(moduleName, hierLevel)`.

## VerilogFile

This class performs input/output of Verilog files.

### Static Method

#### set_read_directory_path(dlist=nil)

Specify the directory in an array when loading the Verilog description
file with read(). The default is ["."] .

#### set_write_directory(dir)

Specify the destination directory for output Verilog files with write().
The default is the current directory.

#### set_extension(ext)

Set the extension when only the module name is specified in read/write.
The default is `".vhd"`.

#### read(fileName, *option)

Parse and load the Verilog description file. The argument is a string of
the file name or module name.

Parsable syntax is a component of a module. module~endmodule block,
port/variable declaration, assign statement, module instance statement,
always block, generate block, etc., where the return value corresponds
to the corresponding object.

When loading module~endmodule blocks, they are automatically registered
in VerilogModule's database (Hash), so you can ignore the return values.
(After loading, you can search using VerilogModule.find() )

option is a loading option. (Omitted/multiple options can be specified)

Example description:

```ruby
VerilogFile.read("ATOP", :port_only)
```

##### Loading options

When loading Verilog files, multiple options can be specified. (In no
particular order)

###### :port_only

Only the module, parameter, and port definitions in the Verilog
description file are parsed and loaded. Other parts are not parsed, so
you can load any description file. Compiler directives such as define
and ifdef are executed. They are the same as read_port_only().

###### :function

Even when :port_only is specified, the function definition
(function~endfunction) description is loaded. Specified when a
function is used in the expression for calculating the bit width of the
port definition.

###### :all_parameter

Even when :port_only is specified, all parameter and localparam
statements except those defined as module arguments are read. Used
when loading localparam referenced within function definitions, etc.

###### :variable

Even when `:port_only` is specified, the variable definition (reg,
wire, integer) description is loaded. Used for loading declarations of
variables referenced within function definitions, for example.

#### read_port_only(fileName, *option)

Only the module, parameter, and port definitions in the Verilog
description file are parsed and loaded. Other parts are not parsed, so
you can load files with any description. Compiler directives such as
define and ifdef are executed.

This is the same as setting the :port_only option in read().

option is the loading option.

Example description:

```ruby
VerilogFile.read_port_only("ATOP", :function, :all_parameter, :variable)
```

##### Loading options

When loading Verilog files, multiple options can be specified. (In no
particular order)

###### :function

Load the function definition (function~endfunction) description.
Specify when a function is used in the expression for calculating the bit width of the
port definition.

###### :all_parameter

Loads all parameter and localparam statements except those defined as
module arguments. Used when loading localparam referenced within
function definitions, etc.

###### :variable

Load variable definitions (reg, wire, integer) descriptions. Used when
loading declarations of variables referenced within function
definitions.

#### write(moduleName, fileName=nil)

Outputs the specified module to a Verilog file. If the file name is
omitted, it will be the module name + extension.

#### read_hierarchically(moduleName)

> **Note**: Currently disabled (commented out) in this version.

After loading the specified module, the modules used internally are also
loaded hierarchically. (Loads the entire description with the module at
the top)

## VhdlFile

This class performs input/output of VHDL files.

### Static Method

#### set_read_directory_path(dlist=nil)

Specify the directory in an array when loading VHDL description files
with read(). The default is ["."] .

#### set_write_directory(dir)

Specify the destination directory for VHDL file output in write(). The
default is the current directory.

#### set_extension(ext)

Set the extension when only the module name is specified in read/write.
The default is `".vhd"`.

#### read(fileName, *option)

Parse and load the VHDL description file. The argument is a string of
the file name or module name. The loaded result is saved as a
VerilogModule object.

##### Loading options

When loading VHDL files, you can specify multiple options: (In no
particular order)

###### :port_only

Only the entity definitions in the VHDL description file are parsed
and loaded. Other parts are not parsed, so you can load any
description file. It is the same as read_port_only().

###### :entity_only

Same as `:port_only`.

#### read_port_only(fileName, *option)

Only the entity definitions in the VHDL description file are parsed and
loaded. Other parts are not parsed, so you can load files with any
description. Same as read_port_only(). Same as when you set the `:port_only` option with `read()`.

option is the loading option.

Example description)

#### write(moduleName, fileName=nil)

Outputs the specified module to a VHDL file. If the file name is
omitted, it will be module name + extension.

#### read_hierarchically(moduleName)

> **Note**: Currently disabled (commented out) in this version.

After loading the specified module, the modules used internally are also
loaded hierarchically. (Loads the entire description with the module at
the top)

## VerilogLineReader

This class performs single-line input in the Verilog file. It also
executes compile instructions.

### Static Method

#### define(macroString, expandString="")

Execute the macro definition. Used when performing a macro definition
before loading a file in a script. The macro defined by this method
remains valid until the undef method is executed.

The following description:

```ruby
VerilogLineReader.define("CLK_PERIOD", "5")
```

has the same meaning as the following Verilog directive:

```verilog
`define CLK_PERIOD 5
```

#### undef(macroName)

Delete macro definitions. Used when deleting macro definitions in
scripts.

Example description:

```ruby
VerilogLineReader.undef("CLK_PERIOD")
```

## VerilogObject

It is the base class for all classes that represent Verilog's data
structure. All classes that inherit from VerilogObject have the
following characteristics.

### Constructor new(arg,arg,arg,,,)

Generate the object. The arguments are variable, and each argument is
added to the object using the add() method. That is, the following:

```ruby
obj = VerilogModule.new(A, B, C)
```

produces the same result as:

```ruby
obj = VerilogModule.new
obj.add(A)
obj.add(B)
obj.add(C)
```

### add(arg) method

The add() method allows you to add components.

Example:

```ruby
verilogModule.add(instance)
verilogModule.add(modulePort)
instance.add(instancePort)
```

**If the argument is a string, it will be the object's name.**
For classes that cannot be named, a NoMethodError exception will be
thrown.

If the argument is an array, add() is executed with each array element
as an argument. That is, the following:

```ruby
verilogModule.add([modulePort1, modulePort2, modulePort3])
```

produces the same result as:

```ruby
verilogModule.add(modulePort1)
verilogModule.add(modulePort2)
verilogModule.add(modulePort3)
```

You can also write things like the following:

```ruby
verilogModule.add(modulePort1).add(modulePort2).add(modulePort3)
```

If the add argument is unsupported, a NoMethodError exception is thrown.

### remove(arg) method

The remove() method allows you to delete components. However, not all
elements that can be remove() can be remove(). If the remove operation
is unsupportable, a NoMethodError exception will be thrown.

### setName(name) method

Equivalent to add(name).

### name method

Returns the name of the object. Classes without names throw a
NoMethodError exception.

## VerilogModule

This class represents the module in Verilog HDL. Since there is a Module
class in Ruby's built-in library, I named it VerilogModule to avoid
confusion.

Also, when loading VHDL or SystemC, it is treated as a VerilogModule
object.

### Static Method

#### new(*args)

You can specify multiple arguments that can be added with add().

#### findModuleByName(moduleFindPattern)

Searches for and returns a VerilogModule object that has already been
loaded. Arguments can be strings or regular expressions. For strings,
the VerilogModule object returns values; for regular expressions, arrays
(elements are VerilogModule objects) return values. Same as find().

#### find(moduleFindPattern)

Same as findModuleByName().

#### delete(moduleName)

Deletes the specified VerilogModule object from the internal database.

#### rename(moduleName,newModuleName)

Rename the specified VerilogModule object (module name).

#### setOutputDeclarationInInputOrder(flag)

If set to true, lines will be output in the same order as the input file
when exporting. The default is false, and the variable declaration part
is output first. When generating with TopGenerator, it must be set to
false. (If set to true, the wire declaration will be output later.)

#### setTreatAllParameterAsArgument(flag)

If set to true, all parameters are treated as module arguments. The
default is false, and only parameters in Verilog2001 format or between
port lists and port declarations (starting with input, output) are
considered module arguments.

### Instance Method

#### add(arg)

Add components to the object. The following can be added:

- string

- ModulePort

- PortDeclaration

- ModuleParameter

- Parameter

- LocalParam

- IntegerDeclaration

- Wire

- Reg

- GenvarDeclartion

- ContinuousAssignment

- Instance

- AlwaysBlock

- FunctionBlock

- TaskBlock

If the argument is a string, it will be the module name. Duplicate names
will be exceptions.

#### remove(arg)

Remove components from the object.

#### setName(moduleName)

Change the module name. Update the name registered in the internal
database (Hash) as well. Since the VerilogModule object is registered
and managed in the internal database (Hash), it is recommended to use
setName(name) rather than add(name) when renaming. (VerilogModule.rename
is also acceptable)

#### name

Returns the module name.

#### portList

Returns the array of module ports.

#### parameterList

Returns an array of parameter arguments for the module.

#### statementList

Returns an array of statements in the main body of the module (excluding
portList, parameterList).

#### findPortByName(findPattern, &getPattern)

Searches for and returns the module ports.

##### Arguments

###### findPattern

Specify the search pattern for the port. The argument type is one
of the following.

- string

- Regular expressions

- VerilogObject Inheritance Class

- VerilogObjectArray Inheritance Class

- Array (elements are strings, regular expressions, VerilogObject)

###### &getPattern

Change the search pattern. (Assuming the findPattern argument is
VerilogObject, VerilogObjectArray)

##### Return value

The return value will be the ModulePort object or an array of those (if
the arguments are regular expressions, arrays, VerilogObjectArray).

#### findInputPortByName(findPattern,&getPattern)

Searches for and returns the module's input port. Other methods are
the same as findPortByName().

#### findOutputPortByName(findPattern,&getPattern)

Searches for and returns the module's output port. Other methods are
the same as findPortByName().

#### findVariableByName(findPattern,getPattern=nil,&getObjName)

Search for and return variable declarations within the module.

##### Arguments

###### findPattern

Specify the search pattern for variable names. The argument type is
one of the following.

- string

- Regular expressions

- VerilogObject Inheritance Class

- VerilogObjectArray Inheritance Class

- Array (elements are strings, regular expressions, VerilogObject)

###### getPattern

The getPattern block allows you to change the search pattern.
(Assuming the findPattern argument is VerilogObject,
VerilogObjectArray)

###### &getObjName

The getObjName block allows you to rename the object being searched.
(You can only target specific types such as wire/reg)

##### Return value

The return value is either the variable declaration object or their
array (if the argument is a regular expression, array,
VerilogObjectArray).

##### Points to Note

Variables declared inside a generate block cannot be searched from the
VerilogModule object. Use the findVariableByName() method of the
GenerateBlock object to search.

#### findNetByName(findPattern,&getPattern)

Searches for variable declarations within the module and returns them.
Otherwise, it is the same as findVariableByName().

#### findWireByName(findPattern,&getPattern)

Searches for and returns wire declarations within the module. Other
methods are the same as findVariableByName().

#### findRegByName(findPattern,&getPattern)

Searches for and returns reg declarations within the module. Other
methods are the same as findVariableByName().

#### findParameterByName(findPattern, &getPattern)

Searches for parameter,localpaam declarations within the module and
returns them. The rest is the same as findVariableByName().

#### findInstanceByName(findPattern,&getPattern)

Search for and return instances within the module.

##### Arguments

###### findPattern

Specify the search pattern for instance names. The argument type is
one of the following.

- string

- Regular expressions

- VerilogObject Inheritance Class

- VerilogObjectArray Inheritance Class

- Array (elements are strings, regular expressions, VerilogObject)

###### getPattern

The getPattern block allows you to change the search pattern.
(Assuming the findPattern argument is VerilogObject,
VerilogObjectArray)

##### Return value

The return value will be an Instance object or an array of those (if the
arguments are regular expressions, arrays, or VerilogObjectArray).

##### Points to Note

Instances declared inside the generate block cannot be searched from the
VerilogModule object. Search using the findInstanceByName() method of
the GenerateBlock object.

#### findInstanceByModuleName(findPattern,&getPattern)

Search for instances by module name and return them. The return value is
an array of Instance objects. The rest is the same as
findInstanceByName().

#### findContinuousAssignmentByName(findPattern,&getPattern)

Search for and return assign statements within the module. The search
target is the string representation on the left side of the assign
statement (including bit ranges, etc.).

##### Arguments

###### findPattern

Specify the search pattern for the assign statement. The argument type
is one of the following.

- string

- Regular expressions

- VerilogObject Inheritance Class

- VerilogObjectArray Inheritance Class

- Array (elements are strings, regular expressions, VerilogObject)

###### getPattern

The getPattern block allows you to change the search pattern.
(Assuming the findPattern argument is VerilogObject,
VerilogObjectArray)

##### Return value

The return value will be either a ContinuousAssignment object or an
array of those (if the arguments are regular expressions, arrays,
VerilogObjectArray)

##### Points to Note

Assign declared inside a generate block cannot be searched from the
VerilogModule object. Search using the findContinuousAssignmentByName()
method of the GenerateBlock object.

#### findAlwaysBlockByName(findPattern,&getPattern)

Search for and return an always block within the module. Only named
blocks can be searched. (Only blocks directly under the always
statement)

##### Arguments

###### findPattern

Specify the search pattern for the always block. The argument type is
one of the following.

- string

- Regular expressions

- VerilogObject Inheritance Class

- VerilogObjectArray Inheritance Class

- Array (elements are strings, regular expressions, VerilogObject)

###### getPattern

The getPattern block allows you to change the search pattern.
(Assuming the findPattern argument is VerilogObject,
VerilogObjectArray)

##### Return value

The return value is either an AlwaysBlock object or an array of those
(if the arguments are regular expressions, arrays, or
VerilogObjectArrays)

##### Points to Note

Always, which is declared inside a generate block, cannot be searched
from the VerilogModule object. Search using the findAlwaysBlockByName()
method of the GenerateBlock object.

#### findFunctionByName(findPattern,&getPattern)

Search for and return function declarations within the module.

##### Arguments

###### findPattern

Specifies the search pattern for function declarations. The argument
type is one of the following.

- string

- Regular expressions

- VerilogObject Inheritance Class

- VerilogObjectArray Inheritance Class

- Array (elements are strings, regular expressions, VerilogObject)

###### getPattern

The getPattern block allows you to change the search pattern.
(Assuming the findPattern argument is VerilogObject,
VerilogObjectArray)

##### Return value

The return value will be either a FunctionBlock object or an array of
those (if the arguments are regular expressions, arrays,
VerilogObjectArray).

##### Points to Note

Functions declared inside a generate block cannot be searched from the
VerilogModule object. Search using the findFunctionByName() method of
the GenerateBlock object.

#### findTaskByName(findPattern,&getPattern)

Search for and return task declarations within the module.

##### Arguments

###### findPattern

Specify the search pattern for the task declaration. The argument type
is one of the following.

- string

- Regular expressions

- VerilogObject Inheritance Class

- VerilogObjectArray Inheritance Class

- Array (elements are strings, regular expressions, VerilogObject)

###### getPattern

The getPattern block allows you to change the search pattern.
(Assuming the findPattern argument is VerilogObject,
VerilogObjectArray)

##### Return value

The return value is either a TaskBlock object or an array of those (if
the arguments are regular expressions, arrays, VerilogObjectArray).

##### Points to Note

Tasks declared inside the generate block cannot be searched from the
VerilogModule object. Search using the findTaskByName() method of the
GenerateBlock object.

#### setConstantValue(name,expr)

Set a value for the parameter (or localparam) specified in the string.
This only affects expression evaluation and does not affect the output
VerilogHDL description. Normally, use setParameterValue(). The arguments
are as follows.

- name = String

- expr = integer value

#### getConstantValueByName(name)

Retrieves the value of the parameter (or localparam) specified in the
string. The return value is an integer. If no value is set by
setConstantValue, the return value will be defined by the parameter (or
localparam) in HDL. An exception will be thrown if a name not defined as
a parameter is specified. The arguments are as follows.

- name = String

#### removeConstantValueByName(name)

Deletes the parameter (or localparam) value specified in the string.
Parameter is only affected during evaluation and does not remove
parameter from the output VerilogHDL description.

#### eachConstantValue(&block)

All constants (parameter, localparam, and constants set in
setParamterValue(), setConstantValue()) are used as arguments to execute
the block. There are two arguments passed to the block: the first is the
constant's name, and the second is the value (integer).

#### setParameterValue(name,value)

Set a value for the parameter. This only affects expression evaluation
and does not affect the output VerilogHDL description. Used when you
want to change the parameter value to process the module. The difference
from setConstantValue() is that Parameter objects or ModuleParameter
objects can be used in the parameter name, and the value of other
parameters or localparams referencing the set parameter is recalculated.
The arguments are as follows.

- name = String or Parameter or ModuleParameter or InstanceParameter

- expr = integer value

#### removeParameterValue(name)

Delete the parameter value. It only affects during evaluation and does
not remove parameter from the output VerilogHDL description. The
arguments are as follows.

- name = String or Parameter or ModuleParameter or InstanceParameter

#### evalEnv

Returns the evaluation environment of the module (EvalEnvironment
class). The EvalEnvironment object contains information about defined
variables and constant values. It is passed as an argument when
calculating values such as eval or bitWidth.

#### to_s

Returns the string representation of the module. The return value is an
array of strings.

#### link

Associate the instance with its module definition. If an expression was
used in the bitwidth definition of the instance's ports, convert it
to a constant value. An exception occurs if it is not a constant
expression.

#### evalGenerateBlock

Internally expand the generate block. This only affects connection
checks and does not change the output VerilogHDL description.

#### build

link and evalGenerateBlock are executed consecutively. You must run
connect before executing it.

#### connect

Generate connection information. Must be executed before executing
check.

#### check

Perform a connection check.

#### check_design

Run connect and check consecutively.

#### generatedList

Returns the result (expanded description) after executing
evalGeneratedBlock. The return value is an array of inherited classes
from VerilogObject.

#### expandGeneratedBlock

Expand the generate block. The Verilog HDL output will also be changed.

#### netList

Returns connection information generated by the connect method. The
return value is an array of the Connection class.

#### findConnectionByName(findPattern,&getPattern)

Search for and return connection information.

findPattern is specified as a string, regular expression, or array
(elements are either strings or regular expressions).

The return value is an array of the Connection class.

#### propergateGroup

Propagates the group set on the instance to the connection net. This
feature is used in the ModuleRefactoring class.

#### clearGroup

Deletes the group set on the instance. This feature is used in the
ModuleRefactoring class.

#### findInstanceByGroup(groupNamePattern=/.*/)

Search for instances by group name. Arguments can be strings or regular
expressions. This feature is used in the ModuleRefactoring class.

#### removeInstanceByGroup(groupNamePattern=/.*/)

Delete instances by group name. Arguments can be strings or regular
expressions. This is a feature used in the ModuleRefactoring class.

#### removeAllContent

Delete all internal module descriptions, leaving only the interface.
Only parameter arguments and port definitions will not be deleted.

#### dup(newModuleName)

Duplicate the module under an alias (newModuleName).

## ModulePort

This class represents the module's ports.

### Static Method

#### new(*args)

You can specify multiple arguments that can be added with add().

### Instance Method

#### add(arg)

Add attributes to the object. Here are the things you can add.

- String = Port name

- Symbol = Configurable values are:
  :input,:output,:inout,:wire,:reg,:signed,:integer

- BitRangeDefinition = BitRangeDefinition class

#### name

Returns the port name. The return value is a string.

#### direction

Returns one of the values :input, :output, or :inout. The return value
is a symbol.

#### signed

Returns :signed or nil. The return value is a symbol.

#### varType

Returns :reg,:wire,:integer or nil. The return value is a symbol.

#### bitRange

Returns the bitrange definition object. If the bitrange definition does
not exist (for 1-bit width), nil is returned.

#### bitWidth(env=nil)

Returns the bitwidth as an integer value. The argument is used in the
constant expression evaluation environment (EvalEnvironment); for nil,
the VerilogModule environment with ModulePort added is used. If you do
not specify an argument in the bitWidth() call before adding to
VerilogModule, an error occurs.

#### bitPattern(env=nil)

Returns the bit width as a bit pattern (integer). The return value can
be expressed by the following formula.

2** Bit width - 1

#### validBitMask(env=nil)

Returns the effective bit position as a bitmask (integer). The return
value can be expressed by the following formula.

`(2 ** bit_width - 1) << LSB_position`

The return value is only valid when the left bound of the bit range is
MSB and the right bound is LSB.

#### changeDirection

Reverse the input/output directions. When entering (:input), switch to
output (:output); when output (:output), switch to input (:input).

#### setLeaveOpen

Set this port to open (not connected) as required. Once set, no open
error will be displayed even during connection check. Also, if a
connection exists, an error will occur.

#### leaveOpen?

Returns the status of whether open (disconnected) is required.

#### to_s

Convert to Verilog HDL format string. Convert to port declaration
format.

## PortDeclaration

This class represents the port declaration of a module. It is
treated the same as the ModulePort class, but when outputting in
VerilogHDL format, it is output to the main body of the module
description rather than the port declaration section. Please use the
ModulePort class instead of this class.

## ModuleParameter

This class represents the parameter declaration used as the module's
argument. In VerilogHDL output, it is output before the port
declaration. (Verilog 2001 format) Parameter not used as an argument
uses the Parameter class (or LocalParam class).

### Static Method

#### new(*args)

You can specify multiple arguments that can be added with add().

### Instance Method

#### add(arg)

Add attributes to the object. Here are the things you can add.

- String = parametername

- BitRangeDefinition = BitRange Definition

- Expression = Class representing the constant expression on the right
  side (Expression inheritance class)

#### name

Returns the string of the parameter name.

#### expression

Returns the constant expression on the right. The return value is the
inheritance class of the Expression.

#### bitWidth(env=nil)

Returns the bit width as an integer value. The argument is the constant
expression evaluation environment (EvalEnvironment), and for nil, the
VerilogModule environment with ModuleParameter added is used.

If you do not specify arguments in the bitWidth() call before adding to
VerilogModule, an error will occur.

#### bitPattern(env=nil)

Returns the bit width as a bit pattern (integer). The return value can
be expressed by the following formula.

2** Bit width - 1

#### validBitMask(env=nil)

Returns the effective bit position as a bitmask (integer). The return
value can be expressed by the following formula.

`(2 ** bit_width - 1) << LSB_position`

The return value is only valid when the left bound of the bit range is
MSB and the right bound is LSB.

#### to_s

Convert to Verilog HDL format string. Parameter declaration format.

## Instance

A class representing a module instance.

### Static Method

#### new(moduleName,instanceName=nil)

##### moduleName

Specify the module name. The argument is either a string or a
VerilogModule object.

If the argument is VerilogModule, it references the module definition
and automatically adds InstancePort.

##### instanceName

Specify the instance name.

### Instance Method

#### add(arg)

Add attributes and components to the object. The following can be added:

- String = instance name

- VerilogModule = Specify the module name. At the same time, an
  InstancePort corresponding to the ports present in the module
  definition is automatically generated.

- InstancePort = Adds ports to the instance.

- InstanceParameter = Add parameter arguments. (Parameter redefinition)

#### remove(arg)

Delete the attribute. However, not all elements that can be remove() can
be remove(). If the remove operation cannot be handled, a NoMethodError
exception will be thrown.

#### name

Returns the instance name

#### moduleName

Returns the module name.

#### moduleRef

Returns the module definition (VerilogModule object).

#### setModuleRef(moduleName)

Set the module definition. Arguments are either strings (module names)
or VerilogModule objects.

#### portList

Returns the array of ports for the instance.

#### findPortByName(findPattern,&getPattern)

Searches for and returns the ports of the instance.

##### Arguments

###### findPattern

Specify the search pattern for the port. The argument type is one
of the following.

- string

- Regular expressions

- VerilogObject Inheritance Class

- VerilogObjectArray Inheritance Class

- Array (elements are strings, regular expressions, VerilogObject)

###### &getPattern

Change the search pattern. (Assuming the findPattern argument is
VerilogObject, VerilogObjectArray)

##### Return value

The return value is either an InstancePort object or an array of those
(if the argument is a regular expression, array, VerilogObjectArray).

#### findInputPortByName(findPattern,&getPattern)

Searches for and returns only the input port. Other than that, it is
the same as findPortByName().

#### findOutputPortByName(findPattern,&getPattern)

Searches for and returns only the output port. Other details are the
same as findPortByName().

#### findOpenPortByName(findPattern,&getPattern)

Searches for and returns only ports that are not connected.
Ports with setLeaveOpen set are excluded. Other ports are the
same as findPortByName().

#### findOpenInputPortByName(findPattern,&getPattern)

Among input ports, only those that are not connected will be
searched for and returned. Ports with setLeaveOpen set are excluded.
Other ports are the same as findPortByName().

#### parameterList

Returns an array of the instance's parameter arguments.

#### findParameterByName(findPattern, &getPattern)

Searches for and returns the instance's parameter argument.

#### eachParameterValue(&block)

Executes the block using the names and values of all parameters held by
the instance as arguments. The parameters within the module, localparam,
and the InstanceParameter set on the instance are targeted. There are
two arguments passed to the block: the first is the parameter's name,
and the second is the value.

#### to_s

Convert to Verilog HDL format. The return value is an array of strings.

#### evalEnv

Returns the evaluation environment of the instance (EvalEnvironment
class). The EvalEnvironment object contains information about defined
variables and constant values. The evaluation environment of the
instance registers the value of the parameter argument, which is used to
calculate the bit width of the instance's ports.

#### link

Search the module definition to generate port correspondence information
and parameter correspondence information. Also perform constantization
of InstancePort.

#### check

Check whether ports and parameters match the module definition.

#### createVerilogModule(moduleName=nil)

Generate a VerlogModule object. The return value is the generated
VerilogModule object. The generated VerilogModule object contains only
Port and parameter definitions.

#### setGroup(group)

Set the group name for instances as strings. This feature is used in the
ModuleRefactoring class. The group name is used as a marker when moving
instances.

#### group

Returns the group name set on the instance. The return value is either a
string or nil. This feature is used in the ModuleRefactoring class.

## InstancePort

A class representing the ports of the instance.

### Static Method

#### new(*args)

You can specify multiple arguments that can be added with add().

### Instance Method

#### add(arg)

Add attributes and components to the object. The following can be added:

- String = Port name

- Expression = Sets the expression to connect to the port
  (expression inheritance class).

- LhsExpression = Sets the assignment expression (LhsExpression
  inheritance class) to connect to the port.

- ModulePort = Copies attributes (name, input/output direction, bit
  range definition) from the module port definition.

- Set the symbol = :input,:output,:inout.

- BitRangeDefinition = Set the bit range definition.

#### name

Returns the port name.

#### direction

Returns a value representing the input/output direction
(:input,:outputor:inout).

#### bitRange

Returns the BitRange Definition object (BitRangeDefinition class).

#### to_s

Convert to Verilog HDL format. The string of return values does not
include input/output direction or bit range definitions.

#### bitWidth(env=nil)

Returns the bitwidth as an integer value. The argument is the constant
expression evaluation environment (EvalEnvironment); for nil, the
environment of the Instance with InstancePort added is used. If you do
not specify an argument in the bitWidth() call before adding to the
Instance, an error occurs.

#### expression

Returns the connection expression (Expression inheritance class or
LhsExpression inheritance class).

#### dup

Generate and return an InstancePort object.

#### link

Refer to the ModulePort definition and copy the input/output direction
and bit range definitions. If the output port (:output) is connected
to an expression (Expression inheritance class), convert it to a
left-side expression (LhsExpression inheritance class, assignable
expression). If a bit range definition exists, convert the constant
expression to a constant value.

#### changeDirection

Reverse the input/output directions. When entering (:input), switch to
output (:output); when output (:output), switch to input (:input).

#### connectedNet

Returns an array of variables (nets) connected to ports. If the
connection to the port is an expression, all variables used in the
expression are included as elements of the array. The variable type can
be either a reference (VariableReference) or an assignment
(LhsVariable).

#### setLeaveOpen

Set this port to open (not connected) as required. Once set, no open
error will be displayed even during connection check. Also, if a
connection exists, an error will occur.

#### leaveOpen?

Returns the status of whether open (disconnected) is required.

## InstanceParameter

A class representing the instance's parameter argument.

### Static Method

#### new(*args)

You can specify multiple arguments that can be added with add().

### Instance Method

#### add(arg)

Add attributes and components to the object. The following can be added:

- Set string = parameter name

- Expression = Set a constant expression (Expression inheritance class)

- Parameter = Copy names and constant expressions from parameter objects

- BitRangeDefinition = Add a bitrange definition expression

#### name

Returns the parameter name.

#### expression

Returns a constant expression object (an expression inheritance class).

#### to_s

Returns a string in Verilog HDL format.

## IntegerDeclaration

This class represents the declaration of the integer variable.

### Static Method

#### new(*args)

You can specify multiple arguments that can be added with add().

### Instance Method

#### add(arg)

Add attributes and components to the object. The following can be added:

- String = Variable Name

- ArrayDefinition = Array definition

#### bitWidth(env=nil)

Returns the bit width as an integer value. The return value is a fixed
value of 32.

#### bitPattern(env=nil)

Returns the bit width as a bit pattern (integer). The return value is a
fixed value of 2**32-1.

#### validBitMask(env=nil)

Returns the effective bit position as a bitmask (integer). The return
value is a fixed value of 2**32-1.

#### to_s

Returns a string in Verilog HDL format (integer variable declaration).

## GenvarDeclaration

This is a class representing the declaration of the genvar variable.

### Static Method

#### new(*args)

You can specify multiple arguments that can be added with add().

### Instance Method

#### add(arg)

Add attributes and components to the object. The following can be added:

- String = Variable Name

- ArrayDefinition = Array definition

#### bitWidth(env=nil)

Returns the bit width as an integer value. The return value is a fixed
value of 32.

#### bitPattern(env=nil)

Returns the bit width as a bit pattern (integer). The return value is a
fixed value of 2**32-1.

#### validBitMask(env=nil)

Returns the effective bit position as a bitmask (integer). The return
value is a fixed value of 2**32-1.

#### to_s

Returns a string in Verilog HDL format (integer variable declaration).

## Reg

This class represents the declaration of the reg variable.

### Static Method

#### new(*args)

You can specify multiple arguments that can be added with add().

### Instance Method

#### add(arg)

Add attributes and components to the object. The following can be added:

- String = Variable Name

- BitRangeDefinition = BitRange Definition

- ArrayDefinition = Array definition

#### bitRange

Returns the bitrange definition (BitRangeDefinition class)

#### signed

:signed or nil is returned.

#### dup

Returns the duplicated object.

#### bitWidth(env=nil)

Returns the bitwidth as an integer value. The argument is the constant
expression evaluation environment (EvalEnvironment); for nil, the
VerilogModule environment with Reg added is used. If no argument is
specified in the bitWidth() call before adding to VerilogModule, an
error occurs.

#### bitPattern(env=nil)

Returns the bit width as a bit pattern (integer). The return value can
be expressed by the following formula.

2** Bit width - 1

#### validBitMask(env=nil)

Returns the effective bit position as a bitmask (integer). The return
value can be expressed by the following formula.

`(2 ** bit_width - 1) << LSB_position`

The return value is only valid when the left bound of the bit range is
MSB and the right bound is LSB.

## Wire

This is the class representing the wire variable declaration.

### Static Method

#### new(*args)

You can specify multiple arguments that can be added with add().

### Instance Method

#### add(arg)

Add attributes and components to the object. The following can be added:

- String = Variable Name

- BitRangeDefinition = BitRange Definition

- ArrayDefinition = Array definition

#### bitRange

Returns the bitrange definition (BitRangeDefinition class)

#### signed

:signed or nil is returned.

#### expression

Returns the expression (WireExpression class) when an expression
(equivalent to an assign statement) exists in the wire statement.

#### dup

Returns the duplicated object.

#### bitWidth(env=nil)

Returns the bitwidth as an integer value. The argument is the constant
expression evaluation environment (EvalEnvironment); for nil, the
VerilogModule environment with Wire is added. If you do not specify an
argument in the bitWidth() call before adding to VerilogModule, an error
occurs.

#### bitPattern(env=nil)

Returns the bit width as a bit pattern (integer). The return value can
be expressed by the following formula.

2** Bit width - 1

#### validBitMask(env=nil)

Returns the effective bit position as a bitmask (integer). The return
value can be expressed by the following formula.

`(2 ** bit_width - 1) << LSB_position`

The return value is only valid when the left bound of the bit range is
MSB and the right bound is LSB.

## WireExpression

A class representing an expression present in the wire declaration.

### Static Method

#### new(*args)

You can specify multiple arguments that can be added with add().

### Instance Method

#### add(arg)

Add attributes and components to the object. The following can be added:

- Expression Inheritance Class

## Parameter

This class represents the parameter declaration used within the module.
In Verilog HDL output, the module body description section is output.

### Static Method

#### new(*args)

You can specify multiple arguments that can be added with add().

### Instance Method

#### add(arg)

Add attributes to the object. Here are the things you can add.

- String = parametername

- BitRangeDefinition = BitRange Definition

- Expression = Constant expression on the right side (Expression
  inheritance class)

#### name

Returns the string of the parameter name.

#### expression

Returns the constant expression on the right. The return value is the
inheritance class of the Expression.

#### bitWidth(env=nil)

Returns the bitwidth as an integer value. The argument is the constant
expression evaluation environment (EvalEnvironment); for nil, the
VerilogModule environment with Parameter added is used. If you do not
specify an argument in the bitWidth() call before adding to
VerilogModule, an error occurs.

#### bitPattern(env=nil)

Returns the bit width as a bit pattern (integer). The return value can
be expressed by the following formula.

2** Bit width - 1

#### validBitMask(env=nil)

Returns the effective bit position as a bitmask (integer). The return
value can be expressed by the following formula.

`(2 ** bit_width - 1) << LSB_position`

The return value is only valid when the left bound of the bit range is
MSB and the right bound is LSB.

#### to_s

Convert to Verilog HDL format string. Parameter declaration format.

## LocalParam

This is the class representing the localparam declaration. The methods
are the same as the Parameter class.

## BitRangeBase

These modules represent bit ranges, array ranges, and so on. Defines
common methods for the BitRangeDefinition, ArrayDefinition, BitSelector,
ElementSelector, LhsBitSelector, and LhsElementSelector classes.

## BitRangeDefinition

A class representing the bitwidth definition of variables and port
declarations. Method descriptions are written in BitRangeBase.

### Static Method

#### new(*args)

You can specify multiple arguments that can be added with add().

### Instance Method

#### add(arg)

Add attributes to the object. Here are the things you can add.

- Expression inheritance class = constant expression for the bit range.
  The first addition is at the leftmost position, and the second
  addition is at the rightmost position.

- Symbol = either of :":" or :"+:" or :"-:"

#### to_s

Returns the string format.

#### toConstant(env)

Converts a constant expression to a constant value.

- env = Constant Expression Evaluation Environment (EvalEnvironment)

#### bitWidth(env)

Returns the bit width as an integer value. The argument is the
evaluation environment for constant expressions (EvalEnvironment).

#### bitPattern(env=nil)

Returns the bit width as a bit pattern (integer). The return value can
be expressed by the following formula.

2** Bit width - 1

#### validBitMask(env=nil)

Returns the effective bit position as a bitmask (integer). The return
value can be expressed by the following formula.

`(2 ** bit_width - 1) << LSB_position`

The return value is only valid when the left bound of the bit range is
MSB and the right bound is LSB.

## ArrayDefinition

A class representing the definition of an array. The method is written
in BitRangeBase.

### Static Method

#### new(*args)

You can specify multiple arguments that can be added with add().

### Instance Method

#### add(arg)

Add attributes to the object. Here are the things you can add.

- Expression inheritance class = Constant expression for the array
  range. The first addition is at the leftmost position, and the second
  addition is at the rightmost position.

- Symbol = either of :":" or :"+:" or :"-:"

#### to_s

Returns the string format.

#### toConstant(env)

Converts a constant expression to a constant value.

- env = Constant Expression Evaluation Environment (EvalEnvironment)

#### bitWidth(env)

Returns the bit width as an integer value. The argument is the
evaluation environment for constant expressions (EvalEnvironment).

#### bitPattern(env=nil)

Returns the bit width as a bit pattern (integer). The return value can
be expressed by the following formula.

2** Bit width - 1

#### validBitMask(env=nil)

Returns the effective bit position as a bitmask (integer). The return
value can be expressed by the following formula.

`(2 ** bit_width - 1) << LSB_position`

The return value is only valid when the left bound of the bit range is
MSB and the right bound is LSB.

## Connection

This class represents connection information. It is generated by the
connect method of VerilogModule and used internally by the check method,
so it is usually not used directly. If you need to split the net, like
the ModuleRefactoring class, you need to directly manipulate the objects
of this class to call methods such as net splitting.

## ContinuousAssignment

This class represents the assign statement.

### Static Method

#### new(*args)

You can specify multiple arguments that can be added with add().

### Instance Method

#### add(arg)

Add components to the object. The following can be added:

- LhsExpression inheritance class = left-hand expression (assignable
  expression)

- Expression inheritance class = right-hand expression

#### expand(env)

Perform the expansion process of the generate block

#### to_s

Convert to Verilog HDL format (string).

## Expression

The base class of the class representing the expression.

## UnaryOp

This is a class representing unary operations.

### Static Method

#### new(*args)

You can specify multiple arguments that can be added with add().

### Instance Method

#### add(arg)

Add components to the object. The following can be added:

- Symbol = Operator

- Expression inheritance class = class to be calculated

#### bitWidth(env)

Returns the bit width as an integer value. The argument is the
evaluation environment for constant expressions (EvalEnvironment).

#### eval(env)

Evaluates the expression and returns an integer value. An error occurs
if it is not a constant expression.

#### expand(env)

Performs the expansion of the generate block. For constant expressions,
returns the degenerated result (NumberConstant). If not a constant
expression, returns the expression as is.

#### to_s

Convert to Verilog HDL format (string).

#### connectedNet

Returns an array of variable references within an expression.

## BinaryOp

This is a class representing binary operations.

### Static Method

#### new(*args)

You can specify multiple arguments that can be added with add().

### Instance Method

#### add(arg)

Add components to the object. The following can be added:

- Symbol = Operator

- Expression inheritance class = class to be calculated. Must be added
  in the order of notation.

#### bitWidth(env)

Returns the bit width as an integer value. The argument is the
evaluation environment for constant expressions (EvalEnvironment).

#### eval(env)

Evaluates the expression and returns an integer value. An error occurs
if it is not a constant expression.

#### expand(env)

Performs the expansion of the generate block. For constant expressions,
returns the degenerated result (NumberConstant). If not a constant
expression, returns the expression as is.

#### to_s

Convert to Verilog HDL format (string).

#### connectedNet

Returns an array of variable references within an expression.

## ConditionalOp

This class represents conditional operations (ternary operations).

### Static Method

#### new(*args)

You can specify multiple arguments that can be added with add().

- Expression inheritance class = class to be calculated. It must be
  added in the order of notation.

### Instance Method

#### add(arg)

Add components to the object. The following can be added:

#### bitWidth(env)

Returns the bit width as an integer value. The argument is the
evaluation environment for constant expressions (EvalEnvironment).

#### eval(env)

Evaluates the expression and returns an integer value. An error occurs
if it is not a constant expression.

#### expand(env)

Performs the expansion of the generate block. For constant expressions,
returns the degenerated result (NumberConstant). If not a constant
expression, returns the expression as is.

#### to_s

Convert to Verilog HDL format (string).

#### connectedNet

Returns an array of variable references within an expression.

## Parenthesis

This is the class representing parentheses.

### Static Method

#### new(*args)

You can specify multiple arguments that can be added with add().

### Instance Method

#### add(arg)

Add components to the object. The following can be added:

- Expression inheritance class = class to be calculated

#### bitWidth(env)

Returns the bit width as an integer value. The argument is the
evaluation environment for constant expressions (EvalEnvironment).

#### eval(env)

Evaluates the expression and returns an integer value. An error occurs
if it is not a constant expression.

#### expand(env)

Performs the expansion of the generate block. For constant expressions,
returns the degenerated result (NumberConstant). If not a constant
expression, returns the expression as is.

#### to_s

Convert to Verilog HDL format (string).

#### connectedNet

Returns an array of variable references within an expression.

## BitConcatenation

This class represents bit concatenation.

### Static Method

#### new(*args)

You can specify multiple arguments that can be added with add().

### Instance Method

#### add(arg)

Add components to the object. The following can be added:

- Expression inheritance class = class to be calculated

- RepeatedBitConcatenationElement class = Repeated description
  (e.g.32{1'b0})

#### to_s

Convert to Verilog HDL format (string).

#### bitWidth(env)

Returns the bit width as an integer value. The argument is the
evaluation environment for constant expressions (EvalEnvironment).

#### eval(env)

Evaluates the expression and returns an integer value. An error occurs
if it is not a constant expression.

#### expand(env)

Performs the expansion of the generate block. For constant expressions,
returns the degenerated result (NumberConstant). If not a constant
expression, returns the expression as is.

#### connectedNet

Returns an array of variable references within an expression.

## NumberConstant

A class representing numeric constants.

### Static Method

#### new(*args)

You can specify multiple arguments that can be added with add().

### Instance Method

#### add(arg)

Add components to the object. The following can be added:

- Integer value

#### bitWidth(env)

Returns the bit width as an integer value. The argument is the
evaluation environment for constant expressions (EvalEnvironment).

#### eval(env)

Evaluates an expression and returns an integer value.

#### expand(env)

Perform the expansion process of the generate block. Return itself as
is.

#### to_s

Convert to Verilog HDL format (string).

## VariableReference

This class represents a variable reference.

### Static Method

#### new(*args)

You can specify multiple arguments that can be added with add().

### Instance Method

#### add(arg)

Add components to the object. The following can be added:

- String = Variable Name

- BitSelector = Select bits

- ElementSelector = Select elements of an array

#### name

Returns the variable name

#### variable_definition(env)

Returns the variable definition. The argument is the evaluation
environment (EvalEnvironment) for the constant expression.

#### bitWidth(env)

Returns the bit width as an integer value. The argument is the constant
expression evaluation environment (EvalEnvironment). If a bit selector
exists, it returns its bit width; if it does not, it returns the bit
width of the variable declaration.

#### validBitMask(env)

Returns the effective bit position as a bitmask (integer). The return
value can be expressed by the following formula.

`(2 ** bit_width - 1) << LSB_position`

The return value is only valid when the left bound of the bit range is
MSB and the right bound is LSB.

#### eval(env)

Returns an integer value when using a constant (parameter, localparam).
If you call eval() outside of parameter, localparam, an error occurs.

#### expand(env)

Performs the expansion of the generate block. For parameter and
localparam, a constant value (NumberConstant) object is generated and
returned. For non-parameter and localparam cases, it returns self.

#### to_s

Convert to Verilog HDL format (string).

## FunctionCall

This class represents a function call.

### Static Method

#### new(*args)

You can specify multiple arguments that can be added with add().

### Instance Method

#### add(arg)

Add components to the object. The following can be added:

- String = Function Name

- Expression inheritance class = arguments

#### name

Returns the function name

#### variable_definition(env)

Returns the function definition. The argument is the evaluation
environment for constant expressions (EvalEnvironment).

#### to_s

Convert to Verilog HDL format (string).

#### bitWidth(env)

Returns the bitwidth of the return value as an integer. The argument is
the evaluation environment (EvalEnvironment) for the constant
expression.

#### eval(env)

Calculates the function value and returns an integer value. An error
occurs if the result is not constant.

#### expand(env)

Performs the expansion of the generate block. If the result is constant,
it generates and returns a constant value (NumberConstant) object. If it
is not a constant expression, it returns self.

## BitSelector

This class represents the bit selection of variables. The method is
written in BitRangeBase.

### Static Method

#### new(*args)

You can specify multiple arguments that can be added with add().

### Instance Method

#### add(arg)

Add attributes to the object. Here are the things you can add.

- Expression inheritance class = constant expression for the bit range.
  The first addition is at the leftmost position, and the second
  addition is at the rightmost position.

- Symbol = either of :":" or :"+:" or :"-:"

#### to_s

Returns the string format.

#### toConstant(env)

Converts a constant expression to a constant value.

- env = Constant Expression Evaluation Environment (EvalEnvironment)

#### bitWidth(env)

Returns the bit width as an integer value. The argument is the
evaluation environment for constant expressions (EvalEnvironment).

#### bitPattern(env=nil)

Returns the bit width as a bit pattern (integer). The return value can
be expressed by the following formula.

2** Bit width - 1

#### validBitMask(env=nil)

Returns the effective bit position as a bitmask (integer). The return
value can be expressed by the following formula.

`(2 ** bit_width - 1) << LSB_position`

The return value is only valid when the left bound of the bit range is
MSB and the right bound is LSB.

## ElementSelector

This class represents elements of an array. Method descriptions are
written in BitRangeBase.

### Static Method

#### new(*args)

You can specify multiple arguments that can be added with add().

### Instance Method

#### add(arg)

Add attributes to the object. Here are the things you can add.

- Expression inheritance class = selection expression for array elements

#### to_s

Returns the string format.

#### toConstant(env)

Converts a constant expression to a constant value.

- env = Constant Expression Evaluation Environment (EvalEnvironment)

#### bitWidth(env)

Returns the bit width as an integer value. The argument is the
evaluation environment for constant expressions (EvalEnvironment).

#### bitPattern(env=nil)

Returns the bit width as a bit pattern (integer). The return value can
be expressed by the following formula.

2** Bit width - 1

#### validBitMask(env=nil)

Returns the effective bit position as a bitmask (integer). The return
value can be expressed by the following formula.

`(2 ** bit_width - 1) << LSB_position`

The return value is only valid when the left bound of the bit range is
MSB and the right bound is LSB.

## LhsExpression

The base class of a class representing a left-hand expression
(assignable expression).

### Static Method

#### convert(expr)

Returns the result of converting the argument expression (Expression
inheritance class = right-sided expression) to a left-sided expression
object. An error occurs if the expression cannot be converted.

## LhsVariable

A class representing the variable on the left side of the assignment
statement.

### Static Method

#### new(*args)

You can specify multiple arguments that can be added with add().

### Instance Method

#### add(arg)

Add attributes to the object. Here are the things you can add.

- String = Variable Name

- LhsBitSelector = Destination bit position

- LhsElementSelector = Destination array element position

#### name

Returns the variable name.

#### to_s

Returns the string format of VerilogHDL.

#### bitSelector

Returns a bit-position object.

#### bitWidth(env)

Returns the bit width as an integer value. The argument is the constant
expression evaluation environment (EvalEnvironment). If a bit selector
exists, it returns its bit width; if it does not, it returns the bit
width of the variable declaration.

#### validBitMask(env)

Returns the effective bit position as a bitmask (integer). The return
value can be expressed by the following formula.

`(2 ** bit_width - 1) << LSB_position`

The return value is only valid when the left bound of the bit range is
MSB and the right bound is LSB.

#### expand(env)

Performs the expansion process of the generate block. Returns self.

#### to_s

Convert to Verilog HDL format (string).

## LhsBitConcatenation

This class represents the bitwise concatenation on the left side of an
assignment statement.

### Static Method

#### new(*args)

You can specify multiple arguments that can be added with add().

### Instance Method

#### add(arg)

Add attributes to the object. Here are the things you can add.

- LhsVariable = Variable to assign

#### to_s

Convert to Verilog HDL format (string).

#### bitWidth(env)

Returns the bit width as an integer value. The argument is the
evaluation environment for constant expressions (EvalEnvironment).

#### validBitMask(env)

Returns the effective bit position as a bitmask (integer). The return
value can be expressed by the following formula.

`(2 ** bit_width - 1) << LSB_position`

The return value is only valid when the left bound of the bit range is
MSB and the right bound is LSB.

#### expand(env)

Performs the expansion process of the generate block. Returns self.

#### connectedNet

Returns the array of destination variables in an expression.

## LhsBitSelector

This class represents the selection of the variable destination bit. The
method is written in BitRangeBase.

### Static Method

#### new(*args)

You can specify multiple arguments that can be added with add().

### Instance Method

#### add(arg)

Add attributes to the object. Here are the things you can add.

- Expression inheritance class = constant expression for the bit range.
  The first addition is at the leftmost position, and the second
  addition is at the rightmost position.

- Symbol = ":" or :"+: "or :"-:" either

#### to_s

Returns the string format.

#### toConstant(env)

Converts a constant expression to a constant value.

env = Constant Expression Evaluation Environment (EvalEnvironment)

#### bitWidth(env)

Returns the bit width as an integer value. The argument is the
evaluation environment for constant expressions (EvalEnvironment).

#### bitPattern(env=nil)

Returns the bit width as a bit pattern (integer). The return value can
be expressed by the following formula.

2** Bit width - 1

#### validBitMask(env=nil)

Returns the effective bit position as a bitmask (integer). The return
value can be expressed by the following formula.

`(2 ** bit_width - 1) << LSB_position`

The return value is only valid when the left bound of the bit range is
MSB and the right bound is LSB.

## LhsElementSelector

This class represents the destination of the array element. The method
is written in BitRangeBase.

### Static Method

#### new(*args)

You can specify multiple arguments that can be added with add().

### Instance Method

#### add(arg)

Add attributes to the object. Here are the things you can add.

- Expression inheritance class = selection expression for array elements

#### to_s

Returns the string format.

#### toConstant(env)

Converts a constant expression to a constant value.

- env = Constant Expression Evaluation Environment (EvalEnvironment)

#### bitWidth(env)

Returns the bit width as an integer value. The argument is the
evaluation environment for constant expressions (EvalEnvironment).

#### bitPattern(env=nil)

Returns the bit width as a bit pattern (integer). The return value can
be expressed by the following formula.

2** Bit width - 1

#### validBitMask(env=nil)

Returns the effective bit position as a bitmask (integer). The return
value can be expressed by the following formula.

`(2 ** bit_width - 1) << LSB_position`

The return value is only valid when the left bound of the bit range is
MSB and the right bound is LSB.

---

## Core File & Class Overview

The following overview describes the source files and internal classes organized under `lib/v_rtl_composer/core/` (in addition to the `core/VHDL/` and `core/SystemC/` front-end directories).

### `AlwaysBlock.rb` (`lib/v_rtl_composer/core/AlwaysBlock.rb`)

This file describes classes related to the always block.

#### AlwaysBlock

A class representing an `always` block body.

#### SensitivityList

A class representing the sensitivitylist of the always block.

#### SensitivityVariable

A class representing variables in sensitivity list.

### `BitRangeBase.rb` (`lib/v_rtl_composer/core/BitRangeBase.rb`)

This file describes common modules for bit ranges and array ranges.

#### BitRangeBase

This module describes methods for bit ranges and array ranges. Includes
in the bit range and array range classes.

#### Allow1bitRange

This module uses flags to allow cases where there is only one expression
in the description of bit ranges or array ranges. It is included in the
class for variable reference and assignment.

### `Connectable.rb` (`lib/v_rtl_composer/core/Connectable.rb`)

#### Connectable

A module included in connectable classes. Methods are written to
generate connection information.

ModulePort, VariableReference, LhsVariable, SensitivityVariable, and
WireExpression.

### `Connection.rb` (`lib/v_rtl_composer/core/Connection.rb`)

#### Connection

This is the class for connection information. It is generated when
VerilogModule.connect is executed. It contains a list of net names,
bit widths and types, a list of destinations (classes that include
Connectable), and information on variable declarations. It also has
connection check functions and methods to split and create new nets
during hierarchical refactoring.

### `ContinuousAssignment.rb` (`lib/v_rtl_composer/core/ContinuousAssignment.rb`)

#### ContinuousAssignment

This is the class for the assign statement.

### `ControlStatement.rb` (`lib/v_rtl_composer/core/ControlStatement.rb`)

This file describes the common modules for control statements. Each
module is used both in the always block (ProceduralStatement.rb) and in
the generate block (GenerateItems.rb).

#### IfStatement

Common module for if statements.

#### ElseStatement

Common module for the else statement.

#### ForStatement

Common module for the for statement.

#### ForInitStatement

Common module for the initial value assignment statement in the for
statement.

#### ForCondExpression

Common module for conditional expressions in the for statement.

#### ForUpdateStatement

A common module for variable updates in the for statement.

#### CaseStatement

This is the common module for the case statement.

#### CaseLabelBase

The base module for the case statement label.

#### CaseLabelStatement

This is the common module for the label statement in the case statement.

#### CaseDefaultStatement

This is the common module for the default label of the case statement.

#### BeginBlock

This is the common module for the begin-end block.

#### ReturnStatement

Common module for the return statement of the function block. Unused.

### `EvalEnvironment.rb` (`lib/v_rtl_composer/core/EvalEnvironment.rb`)

#### EvalEnvironment

It holds information for evaluating constant expressions. VerilogModule,
GenerateBlock, and Instance have EvalEnvironment objects, and it
records and searches the definitions of variables (reg, wire, integer,
genvar, parameter, localparam). For instances, the value of the
InstanceParameter is also recorded. It is also possible to temporarily
change the constant value (parameter).

### `Expression.rb` (`lib/v_rtl_composer/core/Expression.rb`)

This file collectively describes classes representing expressions
(right-hand expressions).

#### Expression

This is the base class of the class representing an expression
(right-hand expression). All other classes inherit from this class.
Methods related to names are implemented to cause errors.

#### UnaryOp

This is a class for unary operations.

#### BinaryOp

This is a class of binary operations.

#### ConditionalOp

This is a class of conditional operations (ternary operations).

#### Parenthesis

This is the class in parentheses.

#### BitConcatenation

This is a class for bitwise concatenation.

#### RepeatedBitConcatenationElement

This is a class used for repeated descriptions within bitwise
concatenations.

#### NumberConstant

This is a class of numeric constants.

#### VariableBase

Common base class for variable references/function calls. Implements
methods related to names.

#### VariableReference

Class for variable references.

#### FunctionCall

The class for the function call.

#### BitSelector

A class for bit (range) selection used in variable references
(VariableReference).

#### ElementSelector

This is the class for selecting array elements used in variable
references (VariableReference).

### `FunctionBlock.rb` (`lib/v_rtl_composer/core/FunctionBlock.rb`)

#### FunctionBlock

This is the class representing the function declaration. The function's
return value is registered in EvalEnvironment with the function name as
the key.

### `GenerateBlock.rb` (`lib/v_rtl_composer/core/GenerateBlock.rb`)

#### GenerateBlock

A class representing the generate block.

### `GenerateItems.rb` (`lib/v_rtl_composer/core/GenerateItems.rb`)

This file collectively describes classes such as control statements used
within the generate block.

#### GenerateItem

This module describes additional methods for control statement classes
within the generate block.

#### GenerateAssignment

This is a class for assignment statements to genvar.

#### GenIfStatement

The class of the if statement inside the generate block.

#### GenElseStatement

The class of the else statement inside the generate block.

#### GenForStatement

The class of the for statement inside the generate block.

#### GenForInitStatement

This is the class for initializing assignments of for statements inside
the generate block.

#### GenForCondExpression

This is the class for conditional checks in the for statement inside the
generate block.

#### GenForUpdateStatement

This is the class for updating the for statement inside the generate
block.

#### GenCaseStatement

The class of the case statement inside the generate block.

#### GenCaseLabelStatement

The class of case statement labels within the generate block.

#### GenCaseDefaultStatement

The case statement in the Generate block is the class with the default
label.

#### GenBeginBlock

This is the class of the begin~end block inside the generate block.

### `Groupable.rb` (`lib/v_rtl_composer/core/Groupable.rb`)

#### Groupable

This module adds methods such as group name settings to instances, etc.
Group names are used during hierarchical refactoring to identify whether
they are subject to change.

### `Instance.rb` (`lib/v_rtl_composer/core/Instance.rb`)

#### Instance

This class represents a module instance.

### `InstanceParameter.rb` (`lib/v_rtl_composer/core/InstanceParameter.rb`)

#### InstanceParameter

A class representing parameter arguments of a module instance.

### `InstancePort.rb` (`lib/v_rtl_composer/core/InstancePort.rb`)

#### InstancePort

A class representing the port of a module instance.

### `LhsExpression.rb` (`lib/v_rtl_composer/core/LhsExpression.rb`)

This file collectively describes classes representing left-hand
expressions (assignable expressions).

#### LhsExpression

This is the base class of a class representing left-hand expressions
(assignable expressions). Provides a conversion method from the
Expression class to the LhsExpression class.

#### LhsVariable

A class representing the variable on the left side. Contains information
on bit range selection and array element selection.

#### LhsBitConcatenation

This class represents the left bit join.

#### LhsBitSelector

This class represents the bit range of the variable on the left.

#### LhsElementSelector

This class represents the array position of the variable on the left.

### `ParameterArgument.rb` (`lib/v_rtl_composer/core/ParameterArgument.rb`)

#### ParameterArgument

This class is used to register the parameter's name and value with
EvalEnvironment. Registration by ParameterArgument is treated as a
temporary value.

### `ProceduralStatement.rb` (`lib/v_rtl_composer/core/ProceduralStatement.rb`)

This file collectively describes the classes of statements used inside
the always, function, and task blocks.

#### ProceduralStatement

A module that integrates additional methods for each class.

#### ProceduralAssignment

This class represents an assignment statement.

#### ProcIfStatement

This class represents an if statement.

#### ProcElseStatement

This is the class representing the else statement.

#### ProcForStatement

This is the class representing a for statement.

#### ProcForInitStatement

This class represents the initialization assignment of a for statement.

#### ProcForCondStatement

This class represents the end condition of a for statement.

#### ProcForUpdateStatement

This class represents the assignment of update values in a for
statement.

#### ProcCaseStatement

This is the class representing the case statement.

#### ProcCaseLabelStatement

This class represents the case statement label.

#### ProcCaseDefaultStatement

This class represents the default label of the case statement.

#### ProcBeginBlock

This class represents the begin~end block.

#### TaskCall

This is the class representing the task call.

#### EmptyStatement

This is a class representing empty text.

### `ProceduralVariableDeclaration.rb` (`lib/v_rtl_composer/core/ProceduralVariableDeclaration.rb`)

#### ProceduralVariableDeclaration

A module that summarizes methods related to variable declarations. Used
in VerilogModule and GenerateBlock.

### `SyntaxRuleBase.rb` (`lib/v_rtl_composer/core/SyntaxRuleBase.rb`)

This file summarizes the classes used to write grammar rules in syntax
parsing.

#### SyntaxRuleBase

These are classes that implement common methods used by each class. All
of the following classes are inheritor classes from SyntaxRuleBase. The
"syntax element" mentioned here refers to the inheritance class from
SyntaxRuleBase.

#### Match

This class checks that the input matches the argument. A mismatch
results in a grammar error. If a match occurs, an action is performed to
load the next input.

#### Equal

This class checks that the input matches the argument. A mismatch
results in a grammatical error. If a match occurs, an action is
executed. The difference from Match is that it does not foreread the
next input even if it matches.

#### Nop

It has no effect on parsing. If the argument has an action, it is
executed. It is often used only to add actions. Also, since the check
results always match, when written at the very end of the Any class, it
functions like the default in the case statement.

#### Sequence

This class verifies that all consecutive syntax elements (SyntaxRuleBase
inheritance classes) match. If all match, an action is executed.

#### Any

This class checks that one of multiple syntax elements (SyntaxRuleBase
inheritance classes) matches. If any of them match, an action is
executed. If none match, a grammar error is reported.

#### If

If the first argument (syntax element) matches, parse the second and
subsequent syntax elements, and if all are satisfied, execute the
action. If the first argument (syntax element) does not match, skip
subsequent parses. Since the If class itself always matches true, use
the Any class if you need to change the syntax during else.

#### While

While the first argument (syntax element) matches, it parses the second
and subsequent syntax elements, and when the first argument (syntax
element) no longer matches, the loop ends and the action is executed.
Used when you want to process from the previous one in repetitive
syntax.

#### RecursiveWhile

The first and second arguments are either syntax elements
(SyntaxRuleBase inheritance classes) or arrays of syntax elements. While
the first argument (syntax element) matches, it reintablishes itself.
Finally, the action is executed. If the first argument (syntax element)
does not match, it checks for the second argument (syntax element). Used
when you want to process the process sequentially from the back in a
repetitive syntax.

### `TaskBlock.rb` (`lib/v_rtl_composer/core/TaskBlock.rb`)

#### TaskBlock

This class represents the task definition block.

### `VariableDeclaration.rb` (`lib/v_rtl_composer/core/VariableDeclaration.rb`)

This file describes the class of variable declarations collectively.

#### VariableDeclaration

The base class of variable declarations.

#### IntegerDeclaration

This is the class for declaring integer variables.

#### GenvarDeclaration

This is the class for declaring a genvar variable.

#### Reg

This is the class for declaring reg variables.

#### Wire

This is the class for the wire variable declaration.

#### WireExpression

The class of the expression (to the right of the assign statement)
described in the wire variable declaration.

#### Parameter

This is the class of the parameter declaration.

#### LocalParam

This is the class for the localparam declaration.

#### BitRangeDefinition

A class for bitrange definitions used in variable declarations.

#### ArrayDefinition

This is the class of array definitions used in variable declarations.

### `VerilogBodyItems.rb` (`lib/v_rtl_composer/core/VerilogBodyItems.rb`)

#### VerilogBodyItems

This module collects the methods to be written in the VerilogModule
body. It is also included in GenerateBlock.

### `VerilogException.rb` (`lib/v_rtl_composer/core/VerilogException.rb`)

This file collects exception classes that occur in this library.

#### VerilogException

The base class of exceptions occurring in this library.

#### VerilogOpenError

This occurs when the Verilog HDL file cannot be loaded.

#### VerilogEOFError

Occurs at the end of the Verilog HDL file. Processing inside the core
class.

#### VerilogSyntaxError

Occurs with a grammar error when loading VerilogHDL files. Also occurs
with unsupported grammar.

#### VerilogNotImplemenationYet

Occurs when features are not implemented. (Unused)

#### VerilogImplementaionError

This occurs when using core API calls that violate the Verilog HDL
specification.

#### VerilogNotConstantExpression

This occurs when a constant expression is calculated when it is not a
constant expression.

#### VerilogDebugException

Occurs during debugging. (Unused)

#### VerilogCheckDesignError

Occurs during connection check errors. (Unused)

#### VerilogAbortException

return Used to interrupt execution during execution. (Unused)

### `VerilogFile.rb` (`lib/v_rtl_composer/core/VerilogFile.rb`)

#### VerilogFile

This is the class for VerilogHDL file input/output.

### `VerilogLex.rb` (`lib/v_rtl_composer/core/VerilogLex.rb`)

#### VerilogLex

This is the lexical parsing class in VerilogHDL. The return value of
lexical parsing is the VerilogToken class.

### `VerilogLineReader.rb` (`lib/v_rtl_composer/core/VerilogLineReader.rb`)

#### VerilogLineReader

This is a class for single-line input in VerilogHDL. Deletes comments
and performs compiler directive processing simultaneously with
single-line input.

### `VerilogMacro.rb` (`lib/v_rtl_composer/core/VerilogMacro.rb`)

#### VerilogMacro

This is a class for handling macros ('define).

### `VerilogModule.rb` (`lib/v_rtl_composer/core/VerilogModule.rb`)

#### VerilogModule

This is the class of the module in VerilogHDL. To distinguish it from
the Module class in Ruby, it is named VerilogModule.

### `VerilogModuleInterface.rb` (`lib/v_rtl_composer/core/VerilogModuleInterface.rb`)

This file describes the interface (ModulePort and ModuleParameter)
classes and related classes in VerilogModule.

#### VerilogModuleInterface

This is the base class that describes common methods of the interface.

#### ModuleParameter

This is the class of the parameter argument in VerilogModule.

#### PortDeclaration

This is the class for port definitions.

#### ModulePort

This is the class for port definitions.

#### FunctionPort

This is the class for defining the arguments of the function.

#### TaskPort

This is the class for defining the arguments of task.

#### FunctionReturnType

This is the class that returns to function.

### `VerilogObject.rb` (`lib/v_rtl_composer/core/VerilogObject.rb`)

#### VerilogObject

It is the base class for all Verilog-related classes. It defines common
methods for each class, such as constructors (new), add methods, remove
methods, and to_s methods.

### `VerilogObjectArray.rb` (`lib/v_rtl_composer/core/VerilogObjectArray.rb`)

This is a class of array objects for bulk connections used in the
TopGenerator class.

#### VerilogObjectArray

The base class for each class for bulk connections.

#### ModulePortArray

A class representing an array of ModulePorts.

#### InstancePortArray

A class representing an array of InstancePorts.

#### WireArray

A class representing an array of wires.

#### RegArray

This class represents an array of Regs.

#### ExpressionArray

A class representing an array of expressions.

#### InstanceArray

A class representing an array of instances.

### `VerilogSyntaxRule.rb` (`lib/v_rtl_composer/core/VerilogSyntaxRule.rb`)

#### VerilogSyntaxRule

This class defines the syntax rules of VerilogHDL. Parse input according
to syntax rules.

### `VerilogToken.rb` (`lib/v_rtl_composer/core/VerilogToken.rb`)

#### VerilogToken

This class represents the results of VerilogHDL's lexical parsing.
