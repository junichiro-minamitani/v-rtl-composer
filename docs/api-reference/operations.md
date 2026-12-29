# Operations & Helper API Reference

**English** | [日本語](../ja/api-reference/operations.md)

* Copyright (c) 2017-2026 Junichiro Minamitani
* Supported by Verification Technology Inc.

[← Back to Documentation Index](../index.md) | [Core API Reference →](./core.md) | [CLI Guide →](../vrtl-check.md)

## Quick Navigation

- [List of Operation Classes](#list-of-operation-classes)
- [TopGenerator Class](#topgenerator-class)
- [ModuleGenerator Class](#modulegenerator-class)
- [HierarchicalInstance Class](#hierarchicalinstance-class)
- [HierarchicalOperation Class](#hierarchicaloperation-class)
- [ModuleRefactoring Class](#modulerefactoring-class)
- [HierarchicalThroughPort Class](#hierarchicalthroughport-class)
- [BufferInsertion Class](#bufferinsertion-class)
- [ExtractConnectInfo Class](#extractconnectinfo-class)
- [Obfuscation Class](#obfuscation-class)
- [ConnectionChecker Class](#connectionchecker-class)
- [FileListParser Class](#filelistparser-class)
- [Helper Method](#helper-method)
- [Operations & Helpers File Overview](#operations--helpers-file-overview)

---

> **Namespace**: All classes, modules, and DSL helper methods (`VRtlComposer::DSL`) documented below are defined under `module VRtlComposer`. Use `include VRtlComposer` for unqualified DSL syntax, or qualify explicitly (e.g., `VRtlComposer::ModuleGenerator`, `VRtlComposer.BitRange(7, 0)`).

## List of Operation Classes

### TopGenerator

This is the class for the integration function of the Top module.

### TopGeneratorConnectInfo

This class is used to describe input information (connection
information) for the integration of the Top module. It is wrapped in
helper methods and is not used as-is.

### HierarchicalInstance

A class representing the hierarchical instance name.

### HierarchicalOperation

Common classes for hierarchical processing.

### ModuleGenerator

This class integrates multiple Top modules at once.

### ModuleRefactoring

This is a class for hierarchical refactoring functionality. Aggregate
multiple instances into a single module.

### HierarchicalThroughPort

This is the class for the hierarchical through-port (net pull-up) function. Pulls
nets from lower hierarchies up to top-level module ports.

### BufferInsertion

This is a class for the buffer insertion function. This is a function
that inserts buffers (module instances) into the port parts of
modules or module instances.

### ExtractConnectInfo

This class outputs connection information within modules in CSV file
format.

### Obfuscation

A class that includes the top module and performs hierarchical
obfuscation. Change the signal name, variable name, instance name,
lower-level module name, port name, and parameter name. Do not change
the port name or parameter name of the top module.

## TopGenerator Class

This is the class for the integration function of the Top module.

> **Note**: For typical multi-module and top-level integration workflows, [`ModuleGenerator`](#modulegenerator-class) is recommended because it invokes `TopGenerator` internally and automates linking, same-name port connection, top-level port promotion, file output, and connection checks. Use `TopGenerator` directly when you need explicit step-by-step control (such as manual `link`, `OutputMux` / `InputDemux` generation, or custom open-port handling).

### Basic Usage

```ruby
require "v_rtl_composer"
include VRtlComposer

# 1. Configure input search paths and output directory
RtlFile.set_read_directory_path(["./rtl"])
RtlFile.set_write_directory("./output")

# 2. Load existing RTL modules (full parse or port-only)
RtlFile.read("FIFO.v")
RtlFile.read("REG.v", :port_only)

# 3. Declare module ports, place instances, link bit widths, and wire connections
topgen = TopGenerator.new("ABTOP")
topgen.generate([ModulePort, [[:input, "clk"], [:input, "reset"]]])
topgen.generate([Instance, "FIFO", "u_fifo"])
topgen.link
topgen.generate([Connection, start_ModulePort(["clk", "reset"]), generate_Net, find_InstancePort("u_fifo")])

# 4. Generate missing submodules, write RTL files, and verify connections
topgen.generate_module
topgen.write_generated_module
topgen.check_design
```

For a fuller reference script (including `OutputMux` / `InputDemux` and inline HDL merging), see `samples/05_other_samples/legacy/top_module_generation.rb`.

### Static Method

#### new(modName)

The argument is the Top module name to be generated, which is either a
string or a VerilogModule object.

### Instance Method

#### generate(commandLine)

The commandLine argument (Array) integrates the Top module.

The argument format can be one of the following.

1.  [ModulePort, Port Specification Array, Rename Block]

2.  [ModulePortArray, Port Specification Array, Rename Block]

3.  [Parameter, name, value]

4.  [Instance, modulename, instancename]

5.  [InstanceParameter, instancename, parametername, value]

6.  [InstancePort, instance name, port specification array, rename
    block]

7.  [InstancePortArray, instanceName, Port Specification Array,
    Rename Block]

8.  [Connection, Start, NetName, End]

9.  [Connection, start point, net name]

10. [Connection, netname, endpoint]

11. [OutputMux, Output Signal Name, Select Signal List, Input Signal
    List]

12. [Multiplexer, output signal name, select signal list, input
    signal list]

13. [InputDeux, input signal name, select signal list, output signal
    list, output value when not selected]

##### Generating module ports

###### Format

```ruby
[ModulePort, Port Specification Array, Rename Block]
[ModulePortArray, Port Specification Array, Rename Block]
```

###### Description

Generate the module ports. Both ModulePort and ModulePortArray are
the same.

###### Arguments

**Port specification array**

An array of port specifications arranged in any number. One
port specification represents one port.

```ruby
Port specification array = [Port specification, Port specification, ...]
```

**Port specifications**

Define the port name, bit width, and input/output direction in an
array format.

```ruby
Port specification = [Direction, Port Name, Bit Width]
```

The types of each element are as follows. If there is no bit width
definition, the width is 1 bit. Elements in the array are in no
particular order.

- Direction=Symbol (one of the values :input :output :inout)

- Port name = String

- BitRange=None or BitRange(number, number)

**Rename block**

This is a block for renaming a port (described in a Ruby script
enclosed with {}). The return value of the block is a string
representing the port name. If there is no rename block, the name
will not be changed.

If a rename block exists, it is applied to all elements (ports) in
the port specification array.

```ruby
Rename block = none or change_name { block description }
```

Example of a block description:

```ruby
change_name { |port| "#{port.name}_ch0" }
```

This description is an example of adding "_ch0" to the end of a
port name.

The block argument is the ModulePort object, the name can be obtained
by the name method, and the input/output direction can be obtained by
the direction method. The return value of the direction method can be
one of :input, :output, or :inout.

The following example is a description for renaming based on
input/output direction.

```ruby
change_name { |port|
  if port.direction == :input then
    "#{port.name}_i"
  else
    "#{port.name}_o"
  end
}
```

The return value of change_name{} is an object (Proc class), so if you
want to use the same description in multiple places, you can assign it
to the variable in advance so you can write (reference) it in multiple
places.

##### Generating module parameters

###### Format

```ruby
[Parameter, name, value]
```

###### Description

**Generate parameters for the module.**

###### Arguments

- **Name = String**

- **Value = integer value or Verilog numeric representation string
  (e.g., "4'b0101")**

##### Instance Generation

###### Format

```ruby
[Instance, modulename, instancename]
```

###### Description

Generate a module instance.

If the module definition is already loaded, it refers to the port
definition and automatically generates the instance's ports. If the
module definition does not exist, you can create a new module. When
generating a new module definition, use the generate_module() method
after instance creation (after port generation).

###### Arguments

**module name**

Specify the module name as a string.

**instance name**

Specify the instance name as a string.

##### Generating instance parameter arguments

###### Format

```ruby
[InstanceParameter, instancename, parametername, value]
```

###### Description

Generate parameter arguments (parameter redefinition) to pass to the
instance.

###### Arguments

- instancename = string

- parametername = string

- Value = integer value or Verilog numeric representation string (e.g.,
  "4'b0101")

##### Generating Instance Ports

###### Format

```ruby
[InstancePort, instanceName, Port Specification Array, Rename Block]
[InstancePortArray, instanceName, Port Specification Array, Rename Block]
```

###### Description

Generate the ports for the instance. Both InstancePort and
InstancePortArray are the same.

###### Arguments

**Instance Name**

Specify the target instance name as a string.

**Port specification array**

An array of any port specification arranged in any order. One
port specification represents one port.

```ruby
Port specification array = [Port specification, Port specification, ...]
```

**Port specifications**

Describe the port name, input/output direction, and bit width in
array format. If the bit width does not exist, it will be 1 bit width.

```ruby
Port specification = [Direction, Port Name, Bit Width]
```

The types of each element are as follows. The elements of the array
may be specified in any order.

- Direction = symbol (values can be one of :input:output:inout)

- Port name = String

- BitWidth = None or BitRange(number, number)

**Rename block**

This is a block for renaming a port (described in a Ruby script
enclosed with {}). The return value of the block is a string
representing the port name. If there is no rename block, the name
will not be changed.

```ruby
Rename block = none or change_name { block description }
```

It is similar to the ModulePort rename block.

##### Creating connections between ports

###### Format

```ruby
[Connection, Start Point, Net Name, End Point]
[Connection, Start Point, Net Name]
[Connection, Net Name, Endpoint]
```

###### Description

Connect the start and end points. The arguments for start point, net
name, and end point are in no particular order.

**Basic operation of connection features**

Search for the starting port (ModulePort or InstancePort) using
regular expressions or string arrays, generate a net with the same
name, and then search for and connect to the port with the same
name as the net (ModulePort or InstancePort).

The net and endpoint can be handled by either search or
generation.

By default, the same name is used when searching for or generating
nets or endpoints, but you can change it using the rename block.

The expression set on the instance's port defaults to the net
name, but it can be changed to a different description.

**Start Point**

The starting point is one of the following.

**start_ModulePort (port search pattern)**

Specify the starting ModulePort.

**start_InstancePort(instance name, port search pattern, expression change block)**

Specify the starting InstancePort. Only one instance can be specified
as the instance name.

The expression change block defines the expression to set (connect to)
the port. If this argument does not exist, the net name is set
as is.

If the starting point does not exist, you must specify the start_Net
with the net name.

**Net Name**

The net name will be one of the following. If either the start or
end point is a ModulePort, the net name must be the same as the
ModulePort name.

**generate_Net (Rename Block)**

Specify the net name to connect to. Automatically generate the
specified net. If no rename block exists, the name will be the
same as the port name at the starting point.

**find_Net (Rename Block)**

Specify the name of the net to connect to. The specified net
must already exist. If the rename block does not exist, it will have
the same name as the port name at the starting point.

**start_Net (net search pattern)**

Used when no starting point exists. In this format, the net name
must already exist.

**set_Constant(value)**

Set a constant value at the start point. The value is an integer or a
string in Verilog numeric notation (e.g., "4'b0101").

**leave_open**

Specifies that nothing is connected to the starting point. If
specified, it will be excluded from bulk connection of unconnected ports,
and unconnected port errors will not be displayed during connection
check. Conversely, if the net is connected to this port, an
error will be displayed during connection check. Multiple instances at
the starting point can be specified.

**set_all_bit (value)**

Set 0 or 1 to all bits at the starting point. Assumed for setting
fixed values for all bits of unconnected ports. Add appropriate bit width
specifying according to the width of the port to be connected.
Multiple instances at the starting point can be specified. Functions
identically to fix_open_input_instance_port() method.

**End Point**

The end point will be one of the following.

**find_InstancePort(instance name, rename block, expression change block)**

Specify the InstancePort for the endpoint. The InstancePort must
already exist.

Specify the target instance by the instance name. Multiple instances
can be specified, but the number of endpoints and start points present
in each instance must be identical.

Specify the port name to connect to in the rename block. If the
rename block does not exist, a port with the same name as the
net name will be searched.

The expression change block defines the expression to set on the
port. If this argument does not exist, the net name is set.

**generate_InstancePort(instance name, rename block, options, expression change block)**

**generate_InstancePort(instance name, options, rename block, expression change block)**

Specify the InstancePort as the endpoint. Automatically generate the
InstancePort.

If the :opposite_direction option is set, an InstancePort is generated
in the opposite direction of the I/O direction from the start point.

Specify the target instance by the instance name. Multiple instances
can be specified, but the number of endpoints and start points present
in each instance must be identical.

Specify the port name for connection in the rename block. If the
rename block does not exist, a port with the same name as the
net name will be generated.

The expression change block defines the expression to set on the
port. If this argument does not exist, the net name is set.

**find_ModulePort (Rename Block)**

Specify the ModulePort as the endpoint. The ModulePort must already
exist.

**generate_ModulePort (Rename Block)**

Specify the ModulePort as the endpoint. Automatically generate the
ModulePort. The direction and bit width of the generated ModulePort
will match the starting point (InstancePort).

**Arguments specifying start, end, and net names**

**instance name**

Specify the instance to be searched by one of the following. Only one
instance is symmetric at the starting point.

- string

- Regular expressions

- array (elements are strings or regular expressions)

**port search patterns**

Specify the port name with one of the following.

- string

- Regular expressions

- array (elements are strings or regular expressions)

**Net search patterns**

Specify the net name with one of the following.

- string

- Regular expressions

- array (elements are strings or regular expressions)

**Rename block**

This is a block for changing the net name or port name
(described in Ruby scripts enclosed in {}).

```ruby
change_name { Block }
```

The return value of a block is a string representing the net name
or port name. If you omit a rename block, the name will not be
changed.

**Example of a block description**

```ruby
change_name { |port| "#{port.name}_ch0" }
```

This description is an example of adding "_ch0" to the end of a
port name.

The block argument for generating the net name is the InstancePort
object, and the block argument for generating the port name is the
Wire object. In both cases, you can get the object's name using the
name method. If the argument is InstancePort, you can get the
input/output direction using the direction method. The return value of
the direction method can be :input,:output,:inout.

The following is an example of renaming in input/output.

```ruby
change_name { |port|
  if port.direction == :input then
    "#{port.name}_i"
  else
    "#{port.name}_o"
  end
}
```

**Expression Change Block**

This is a block for modifying the expression that connects to an
InstancePort (described in a Ruby script enclosed in {}).

```ruby
change_expression { block }
```

The return value of a block is a string representing a Verilog
expression. If there is no expression change block, the net name
is connected as is.

**When there is only one block argument**

The argument is a Wire object.

```ruby
change_expression { |net| "#{net.name}[5:3]" }
```

This description is an example of adding "[5:3]" to the end of a
net name.

**When there are two block arguments**

Arguments are arranged in the order of Wire objects, then Instance
objects.

```ruby
change_expression { |net, instance|
  m = instance.name.match(/(\d+)$/) && "#{net.name}[#{m[1]}]"
}
```

This description is an example of a "bit-split connection" where the
number at the end of the instance name is connected to the
corresponding bit on the net.

**When there are 3 block arguments**

The arguments are in the order of Wire object, Instance object, and
InstancePort object.

**Bit Range Specification**

Used when specifying only a bit range for a net connection to an
InstancePort.

```ruby
BitSelect(left, right=nil)
```

The return value is an expression change block that specifies the bit
range. This corresponds to specifying only the bit range in an
expression change block (change_expression) and cannot be used
simultaneously with an expression change block (change_expression).

**When there is only one argument**

The argument is specified as a 1-bit net name.

```ruby
find_InstancePort("inst", "addr", BitSelect(11))
```

This description is an example of adding "[11]" to the end of a
net name, becoming addr[11].

**When there are two arguments**

The argument specifies the bit range (leftmost, rightmost).

```ruby
find_InstancePort("inst", "addr", BitSelect(11, 0))
```

This description is an example of adding "[11:0]" to the end of a
net name, becoming addr[11:0].

##### Generating output multiplexers

###### Format

```ruby
[OutputMux, Output Signal Name, Select Signal List, Input Signal List]
[Multiplexer, output signal name, select signal list, input signal list]
```

###### Description

Generates a multiplexer statement as an assign statement that selects
multiple input signals and outputs a single signal. It is intended for
purposes such as generating test circuits. It has the same functionality
as the generate_multiplexer() method, but the method of specifying
arguments differs.

Example of generation:

```verilog
assign output_signal = selection_signal_1 ? input_signal_1 :
                       selection_signal_2 ? input_signal_2 :
                       selection_signal_3 ? input_signal_3 : ... : input_signal_n;
```

All signals used here must be pre-generated (declared).

###### Arguments

**Output Signal Name**

Specify the output signal name (to the left of the assign statement) as
a string.

**Select signal list**

Describe the selection signal in the form of a Ruby array like the
following.

```ruby
[Selection Signal 1, Selection Signal 2, Selection Signal 3, ..., Selection Signal n]
```

- The select signal is a string. You can write not only the signal
  name but also the Verilog expression.

- All select signals must be 1 bit wide. Also, they must be one-hot
  logic.

- It must match the number of input signal lists.

**Input Signal List**

Describe the input signal in the form of a Ruby array as follows.

```ruby
[Input signal 1, input signal 2, input signal 3, ..., input signal n]
```

- The input signal is a string. You can write not only the signal name
  but also the Verilog expression.

- All input signals must have the same bit width.

- It must match the number of select signals in the list.

##### Generating input signal demultiplexers

###### Format

```ruby
[InputDemux, input signal name, select signal list, output signal list, output level when not selected]
```

###### Description

Generate a demultiplexer description that switches input signals to
multiple output destinations as an assign statement. It is intended for
purposes such as generating test circuits. It has the same functionality
as the generate_demultiplexer() method, but the method of specifying
arguments differs.

Example of generation:

```verilog
assign output_signal_1 = select_signal_1 & input_signal;
assign output_signal_2 = selection_signal_2 & input_signal;
...
assign output_signal_n = selection_signal_n & input_signal;
```

Also, if you specify the output level when not selected to 1, the
following description will be generated.

```verilog
assign output_signal = ~select_signal | input_signal;
```

All signals used here must be pre-generated (declared).

###### Arguments

**Input signal name**

Specify the input signal name as a string. You can write not only
variable names but also Verilog expressions.

**Select signal list**

Describe the selection signal in the form of a Ruby array like the
following.

```ruby
[Selection Signal 1, Selection Signal 2, Selection Signal 3, ..., Selection Signal n]
```

- The select signal is a string. You can write not only the signal
  name but also the Verilog expression.

- All select signals must be 1 bit wide. Also, they must be one-hot
  logic.

- The number of output signal lists must be the same.

**Output Signal List**

Describe the output signal in the form of a Ruby array like the
following.

```ruby
[Output signal 1, output signal 2, output signal 3, ..., output signal n]
```

Alternatively, you can specify the output level when not selected as
follows.

```ruby
[
  [Output Signal 1, Output Level 1 when not selected],
  [Output Signal 2, Output Level 2 when not selected],
  ...,
  [Output signal n, output level n when not selected]
]
```

- The output signal is a string. You can write not only the signal name
  but also Verilog expressions (left-hand expressions in assign
  statements).

- All output signals must have the same bit width.

- It must match the number of select signals in the list.

- When not selected, output levels are expressed as integer values of 0
  or 1. 0 generates an AND description, and 1 generates an OR
  description.

- Descriptions combining only output signals and output levels when not
  selected can be mixed together.

**Output level when not selected**

When not selected, the output level is described in the following Ruby
array format.

If omitted, all array elements are considered
0. If the output level specification for unselected data overlaps with the specified output level in [**Output Signal List**](#output-signal-list), the specification here will be ignored.

```ruby
[Output Level 1 when not selected, Output Level 2 when not selected, ..., Output Level n when not selected]
```

- When not selected, output levels are expressed as integer values of 0
  or 1. 0 generates an AND description, and 1 generates an OR
  description.

- The number of output signal lists must be the same.

#### connect_same_name_instance_ports(port search pattern, net rename block)

Automatically connects identical ports with identical port names
among the instance's unconnected ports. If no
module port definition or wire definition with the same port
name exists, a wire declaration is automatically added. Ports set to
leave_open are excluded.

##### Arguments

###### port search pattern

Specify the port to be connected to. If omitted, all unconnected ports
will be targeted.

- string

- Regular expressions

- Array (elements are either strings or regular expressions)

###### Net Name Change Block

Specify a block (described in Ruby scripts enclosed in {}) that
generates the name of the wire connected to the instance port. If
omitted, a wire identical to the port name will be generated.

```ruby
change_name { Block }
```

The block return value is a string representing the net name.

**Example of a block description**

```ruby
change_name { |netName| "#{netName}_ch0" }
```

This description is an example of adding "_ch0" to the end of a net
name. Unlike when used as an argument in the generate method, here the
block argument is a string.

#### connect_open_instance_ports_to_module_ports (port search pattern, net name change block)

Connect the instance's unconnected ports to the
module ports. If a module port with the same name exists,
connect to it; if not, a module port is automatically added.
Ports set to leave_open are excluded.

##### Arguments

###### port search pattern

Specify the port to be connected to. If omitted, all unconnected ports
will be targeted.

- string

- Regular expressions

- Array (elements are either strings or regular expressions)

###### Net Name Change Block

Specify a block (described in a Ruby script enclosed with {}) that
generates the name of the module port connected to the instance
port. If omitted, a module port identical to the port name
will be generated.

```ruby
change_name { Block }
```

The block return value is a string representing the net name.

**Example of a block description**

```ruby
change_name { |netName| "#{netName}_ch0" }
```

This description is an example of adding "_ch0" to the end of a net
name. Unlike when used as an argument in the generate method, here the
block argument is a string.

#### fix_open_input_instance_port(instance name, port search pattern, fixed value)

Set a fixed value for the instance's input ports that are not
connected to anything.

##### Arguments

###### instance name

Specify the instance name. It will be one of the following.

- string

- Regular expressions

- Array (elements are either strings or regular expressions)

###### port search patterns

Specify the target ports. If omitted, all ports will be
targeted. It will be one of the following.

- string

- Regular expressions

- Array (elements are either strings or regular expressions)

###### Fixed value

Specify the fixed value to set as an integer. If omitted, it will be 0.

- Specify all0.

- Specify all1.

- Set as other decimal values.

#### generate_multiplexer (output signal name, input signal list, options)

Generates a multiplexer statement as an assign statement that selects
multiple input signals and outputs a single signal.

Example of generation:

```verilog
assign output_signal = selection_signal_1 ? input_signal_1 :
                       selection_signal_2 ? input_signal_2 :
                       selection_signal_3 ? input_signal_3 : ... : input_signal_n;
```

All signals used here must be pre-generated (declared).

##### Arguments

###### Output Signal Name

Specify the output signal name (to the left of the assign statement) as
a string.

###### Input Signal List

Describe the combination of input and selection signals in the following
Ruby array format.

```ruby
[
  [Selection Signal 1, Input Signal 1],
  [Selection Signal 2, Input Signal 2],
  [Selection Signal 3, Input Signal 3],
  ...
  [Selection Signal n, Input Signal n]
]
```

- Both the selection signal and the input signal are strings.

- Both the selection and input signals can be described not only by the
  signal name but also by Verilog expressions.

- The bit widths of all input signals must be the same.

- All select signals must be 1 bit wide. Also, they must be one-hot
  logic.

###### Options

Specify whether to generate in the form of ternary operator (conditional
operator), AND-OR, or simple OR. If omitted, it will be a ternary
operator (conditional operator). The values that can be specified are
one of the following.

- :cond_op

- :and_or

- :or

In OR format, selection signals 1~n are not used, so the selection
signal can be nil as well.

For conditional operators, the last condition (selection signal n) is
not used, so nil is also acceptable.

#### generate_demultiplexer (Input signal name, output signal list)

Generate a demultiplexer statement as an assign statement that switches
the input signal to multiple output destinations.

Example of generation:

```verilog
assign output_signal_1 = select_signal_1 & input_signal;
assign output_signal_2 = selection_signal_2 & input_signal;
...
assign output_signal_n = selection_signal_n & input_signal;
```

Also, if you specify the output level when not selected to 1, the
following description will be generated.

```verilog
assign output_signal = ~select_signal | input_signal;
```

All signals used here must be pre-generated (declared).

##### Arguments

###### Input signal name

Specify the input signal name as a string.

###### Output Signal List

Describe the combination of output and selection signals in the form of
a Ruby array as follows.

```ruby
[
  [Select Signal 1, Output Signal 1, Output Level When Not Selected],
  [Select Signal 2, Output Signal 2, Output Level When Not Selected],
  [Select signal 3, output signal 3, output level when not selected],
  ...
  [Select signal n, output signal n, output level when not selected]
]
```

- Both the selection signal and the output signal are strings.

- Both the selection and output signals can be described not only by
  signal names but also by Verilog expressions.

- The bit width of all output signals must be the same.

- All select signals must be 1 bit wide. Also, they must be one-hot
  logic.

- When not selected, output levels are expressed as integer values of 0
  or 1. 0 is optional.

#### topModule

Returns the object of the top module being generated (VerilogModule
class).

#### generate_module

If there is no existing module definition among instances generated by
generate([Instance,,,,]), the corresponding module will be
automatically generated. The generated module will only describe the
port definition.

#### link

Finalize the bit width definition for InstancePort. Specifically, search
for the corresponding module definition and copy the bit width and
input/output direction information of the corresponding port to
InstancePort. At the same time, if parameter is used in the bit width in
the module-side port definition, convert it to a constant value.

#### check_design

Perform a connection check.

#### write_generated_module

Outputs the Verilog HDL description of the module generated by the top
module and generate_module() to a file.

## ModuleGenerator Class

This class integrates multiple hierarchies (modules) at once.
Internally, this class uses the TopGenerator class.

### Static Method

#### new

Creates a ModuleGenerator object.

### Instance Method

#### generate(commandLine)

The commandLine argument (Array) generates modules. The argument format
can be one of the following.

1.  [Regular expression,
    TopGenerator command... ]

2.  [Module name,
    TopGenerator command...] ]

Generate each module in the following order.

1.  Global generate command (Argument form 1) Execute
    the module name that matches the regular expression

2.  Module-specific generation commands (Argument form 2)

3.  Connect two unconnected ports with the same name
    ([`connect_same_name_instance_ports`](#connect_same_name_instance_portsport-search-pattern-net-rename-block))

4.  Connect the unconnected port to the module port
    ([`connect_open_instance_ports_to_module_ports`](#connect_open_instance_ports_to_module_ports-port-search-pattern-net-name-change-block))

5.  Automatic submodule generation ([`generate_module`](#generate_module))

6.  Output of the generated module's file
    ([`write_generated_module`](#write_generated_module))

7.  Connection check ([`check_design`](#check_design))

Note that the Connection command
([Creating connections between ports](#creating-connections-between-ports))
automatically before executing the link command ([`link`](#link)) is executed.

##### Specifying global generation commands

###### Format

```ruby
[Regular expression, TopGenerator command, ...]
```

###### Description

When generating module names matching regular expressions, apply the
TopGenerator command as an argument. Multiple commands can be specified,
and all commands matched during module generation are applied.

###### Arguments

**Regular expressions**

Specify conditions that match the module name to which the subsequent
TopGenerator command will be applied.

**TopGenerator command**

Module generation command ([`generate(commandLine)`](#generatecommandline) arguments) is described.
Multiple entries can be written.

##### Specifying the module generation command

###### Format

```ruby
[Module name, TopGenerator command, ...]
```

###### Description

Generate the module.

###### Arguments

**Module Name**

Specify the name of the module to be generated as a string.

**TopGenerator command**

Module generation command ([`generate(commandLine)`](#generatecommandline) arguments) is described.
Multiple entries can be written.

#### set_skip_already_connected_ports

Even if you specify connection to an already connected port, no
error is thrown (ignored), and the next process proceeds. Call before
executing generate().

#### set_skip_auto_instance_port_connection

Skips automatic connections between unconnected ports with the same name.
Calls before executing generate().

#### set_skip_auto_module_port_generation

Skip the automatic connection of unconnected ports to module ports.
Call before executing generate().

#### setPrintBackTrace

For library debugging. Usually not used.

## HierarchicalInstance Class

A class representing the hierarchical instance name.

### Static Method

#### new(hierInstString)

Generate a HierarchicalInstance object using the hierarchical instance
name string as an argument.

#### setSeparator(sep)

Set the hierarchy delimiter. The default value is "/".

### Instance Method

#### length

Returns the number of hierarchies

#### first

Returns the name of the very first instance in the hierarchy.

#### rest

Returns the instance of the lower hierarchy (HiearchicalInstance
object).

#### parent

Returns an instance of the hierarchy one level above
(HiearchicalInstance object).

#### shift

Move down one hierarchy.

#### targetInstance?

Proceed to the lowest level to indicate that this is the intended
instance.

#### empty?

Indicates that there is no hierarchy.

#### each(&block)

Execute blocks using the instance names of each hierarchy as arguments.

#### to_s

Convert to string format.

## HierarchicalOperation Class

This is the common class for hierarchical processing. Operation classes
that require hierarchical processing are written by inheriting from this
class.

### Static Method

#### new (module name)

Use the top-level module name for hierarchical processing as an
argument.

### Instance Method

#### build_hierarchically (module name)

Perform build processing hierarchically. If arguments are omitted,
execution starts from the top-level hierarchy.

#### uniquify_hierarchically (module name, hierarchical instance name)

Uniquify processing is performed hierarchically. If modules that are
referenced (instanced) multiple times exist in the hierarchical path
specified by the hierarchical instance name (HierarchicalInstance), copy
them under another name.

#### expand_hierarchically (module name, hierarchical instance name)

Perform the expansion process of generate blocks hierarchically. If
generate blocks exist in the hierarchical path specified by the
hierarchical instance name (HierarchicalInstance), expand them.

#### connect_hierarchically (module name)

Generate connection information hierarchically. If arguments are
omitted, execution starts from the top-level hierarchy.

#### check_hierarchically (module name)

Perform connection checks hierarchically. Perform connection information
generation and checks consecutively. If arguments are omitted, execution
starts from the top-level hierarchy.

#### check_design

Perform connection checks hierarchically. The actual process calls
build_hierarchically(), check_hierarchically(), in order.

#### set_all_instance_check(value)

Setting this to true applies to all instances in a hierarchical
connection check. If a single module is instanced multiple times, the
same module will be checked multiple times. This is used when a single
module has multiple instances with the parameter argument
(InstanceParameter). By default, it is false and only one connection
check per module.

#### write_update_module

Only the modified modules are output to the file.

## ModuleRefactoring Class

This is a class for hierarchical refactoring functionality. Aggregates
multiple instances into a single module. Assumed for uses such as
automatic generation of modules corresponding to power domains. Inherits
from the HierarchicalOperation class.

### Static Method

#### new (module name)

Specify the top module name to perform the hierarchical refactoring
feature.

### Instance Method

#### refactor (list of instance names to move, group names)

##### List of instance names to be moved

Specify the instance name to be moved in an array of any of the
following elements.

- string

- HierarchicalInstance

For strings, they are converted to HierarchicalInstance, so the
hierarchical delimiter must match the settings of HiearchicalInstance.

##### Group Name

Specify the group name to be refactored as a string.

The new module name generated after refactoring will be
"TopModuleName_GroupName."

## HierarchicalThroughPort Class

This is the class for the lower-level net pull-out function. Pulls
the port from the net in the lower-level to the top level.
Inherits from the HierarchicalOperation class

### Static Method

#### new (module name)

Specify the module name to pull from the lower-level hierarchy net.
Pull up to this hierarchy.

### Instance Method

#### set_port_name_generator{Block}

Specifies how to generate port names when pulling up a net. By
default, it is set to "Net Name_port".

Example of a block:

```ruby
set_port_name_generator { |net| "#{net.name}_debug" }
```

The block argument becomes a Wire object, and the name is obtained using
the name method. Note that port names can only be changed when
generating output ports.

#### set_port_direction (direction)

Set the direction of the ports to be generated. The setting value is
either :input or :output. The default is :output.

#### generate_through_port (Hierarchical Instances, NET Search Patterns)

##### Arguments

###### Hierarchical instance

Specify the hierarchical instance to be retrieved. The type is either a
string or the HierarchicalInstance class.

###### Net search patterns

Specify the net name to retrieve as a string, regular expression, or
array (elements are either strings or regular expressions).

## BufferInsertion Class

This is a class for the buffer insertion function. This function inserts
buffers into module ports or instance ports. Not only buffers
but any module can be inserted. Insertion modules require parameters to
vary the bit width of signal lines.

### Static Method

#### new (module name)

Specify the module name to insert the buffer.

### Instance Method

#### set_buffer_cell (module name)

Specify the module name of the buffer to insert.

#### set_buffer_cell_port_name (input port name, output port name)

Specify the input and output port names of the buffer as strings.

#### set_buffer_cell_parameter_name (parameter name)

Specify the name of the parameter as a string that specifies the bit
widths of the buffer's input and output ports.

#### set_instance_name_generator {block}

Set the block that generates the instance name of the buffer to be
inserted. The default is "BufferName_6-digit number."

Example of a block:

```ruby
set_instance_name_generator { |net, num| "%s_buf_%04d" % [net.name, num] }
```

In this case, the "net name_buf_4 digit number" will be used.

#### set_net_name_generator {block}

Set the block to generate the net name to generate. The default is
"Net Name _buf".

Example of a block:

```ruby
set_net_name_generator { |net| "#{net.name}_buf_replaced" }
```

#### insert_buffer_at_instance_port (instance search pattern, port search pattern)

Inserts a buffer into the port portion of the specified instance
(outside the instance). Set either the instance search pattern or the
port search pattern, or one of the following.

- string

- Regular expressions

- array (elements are strings or regular expressions)

#### insert_buffer_at_module_port (port search pattern)

Inserts a buffer into the specified module port part (inside the
module). Set one of the following port search patterns.

- string

- Regular expressions

- array (elements are strings or regular expressions)

#### check_design

Perform connection check

#### write_module

Output the module to a file

## ExtractConnectInfo Class

This class outputs connection information within modules in CSV file
format.

### Static Method

#### new (module name)

Specify the module name to output connection information. The argument
is either a string or a VerilogModule object.

### Instance Method

#### write_to_csv(filename)

Specify the output CSV file name. The output format is as follows.

```text
Source instance name, output port name, input destination instance name, input port name, expression
```

When connecting to module ports, the instance name will not be
output.

If constant values or expressions are written on the instance port, the
expression will be output. (In a normal net connection, the expression and
net name will be the same, and no expression will be output.)

If the bit width of the output port does not match the bit width of
the input port, a bit selection description is added.

## Obfuscation Class

A class that includes the top module and performs hierarchical
obfuscation. Change the signal name, variable name, instance name,
lower-level module name, port name, and parameter name. Do not change
the port name or parameter name of the top module.

### Static Method

#### new (module name)

Specify the module name to perform obfuscation. The argument is a string
or a VerilogModule object.

### Instance Method

#### set_module_header(string)

During obfuscation, the lower-level module name is changed, but the
string specified in the argument is appended to the header of the new
module name.

#### set_dont_touch(module name)

Specify the submodule name that should not be obfuscated. The argument
is a string or a VerilogModule object.

#### execute

Perform obfuscation.

#### newModuleNameList

Returns an array of obfuscated and modified submodule names.

## ConnectionChecker Class

`ConnectionChecker` (`lib/v_rtl_composer/operations/ConnectionChecker.rb`) performs single-level or full-hierarchy RTL connection checks programmatically. It is the core engine behind the [`v-rtl-check-connection`](../vrtl-check.md) CLI tool.

### Static Method

#### `new(top_module:, rtl_files: [], port_only_files: [], include_dirs: ["."], hierarchical: false, treat_all_parameters_as_arguments: true, verbose: true)`

Creates a `ConnectionChecker` instance.

- `top_module`: Top module name (String).
- `rtl_files`: Array of RTL file paths to read (in single-level mode, non-top files are automatically loaded with `:port_only, :all_parameter`).
- `port_only_files`: Array of RTL file paths always loaded with `:port_only, :all_parameter`.
- `include_dirs`: Array of include search directories passed to `RtlFile.set_read_directory_path`.
- `hierarchical`: When `true`, runs `HierarchicalOperation#check_design` with `set_all_instance_check`; otherwise checks only `top_module`.
- `treat_all_parameters_as_arguments`: When `true`, enables `VerilogSyntaxRule.treat_all_parameters_as_arguments`.
- `verbose`: Controls progress output to stdout.

### Instance Method

#### `run`

Loads all configured RTL files and executes the connection check. Raises `VerilogImplementationError` if `top_module` is not found.

## FileListParser Class

`FileListParser` (`lib/v_rtl_composer/operations/FileListParser.rb`) parses EDA-style filelists (supporting `-f`, `-v`, `-y`, `+incdir+`, `+libext+`, `//` comments, and `$VAR`/`${VAR}` environment variable expansion).

### Static Method

#### `FileListParser.collect_dir_hdl_files(dir)`

Returns a sorted array of HDL files (`.v`, `.sv`, `.vhd`, `.vhdl`) inside `dir`.

### Instance Method

#### `parse(flist_path)`

Parses `flist_path` (recursively expanding nested `-f` directives) and returns a Hash with keys `:files`, `:library_files`, and `:include_dirs`.

## Helper Method

helper_method.rb. It wraps the complicated class generation procedure
for ease of use, and is used to make scripts and connection information
easier to read.

### Methods to make scripts easier to read

#### BitRange (left, right)

Used when describing the definition of a ModulePort, etc. The return
value is the BitRangeDefinition object.

#### read_verilog_string (string)

Parse the Verilog description of the string.

Parsable syntax is a component of a module. module~endmodule blocks,
port/variable declarations, assign statements, instance statements,
always blocks, generate blocks, etc., where the return value corresponds
to the corresponding object.

If a string contains multiple module components, the corresponding array
of objects will be the return value.

#### verilog_expression (string)

Parse the expression described in Verilog description of the string.
Parsable syntax is an expression that can be written on the right side
of an assignment statement. The return value is an object of the
Expression inheritance class.

To generate a left-hand expression (assignable expression), parse it
with verilog_expression() and then use LhsExpression.convert().

### Methods to make connection information easier to see

It wraps the object generation of TopGeneratorConnectInfo and uses it as
an argument to the TopGenerator.generate() method. For details, see
[Connection,,,] in generate().

1.  start_InstancePort(instName,findPattern,expressionGenerator=nil)

2.  start_ModulePort(findPattern)

3.  start_Net(findPattern)

4.  generate_Net(nameGenerator=nil)

5.  find_Net(nameGenerator=nil)

6.  set_Constant(expression)

7.  find_InstancePort(instName,nameGenerator=nil,expressionGenerator=nil)

8.  generate_InstancePort(instName,nameGenerator=nil,option=nil,expressionGenerator=nil)

9.  generate_InstancePort(instName,option=nil,nameGenerator=nil,expressionGenerator=nil)

10. find_ModulePort(nameGenerator=nil)

11. generate_ModulePort(nameGenerator=nil)

12. change_name(&nameGenerator)

13. change_expression(&expressionGenerator)

14. BitSelect(left, right=nil)

---

## Operations & Helpers File Overview

This section lists the class overview for the operation and helper source files (reorganized under `lib/v_rtl_composer/operations/` and `lib/v_rtl_composer/helpers/`).

### `BufferInsertion.rb` (`lib/v_rtl_composer/operations/BufferInsertion.rb`)

#### BufferInsertion

This class implements the buffer insertion function (operation class).

### `HierarchicalInstance.rb` (`lib/v_rtl_composer/operations/HierarchicalInstance.rb`)

#### HierarchicalInstance

A class representing a hierarchical instance. Used in several operation
classes.

### `HierarchicalOperation.rb` (`lib/v_rtl_composer/operations/HierarchicalOperation.rb`)

#### HierarchicalOperation

This class provides functions such as hierarchical connection checking.
It serves as the basis for several operation classes.

### `HierarchicalThroughPort.rb` (`lib/v_rtl_composer/operations/HierarchicalThroughPort.rb`)

#### HierarchicalThroughPort

This class implements the function to raise the net from a lower
hierarchy to a higher level. (Operation Class)

### `ModuleRefactoring.rb` (`lib/v_rtl_composer/operations/ModuleRefactoring.rb`)

#### ModuleRefactoring

This class implements the hierarchical refactoring feature (operation
class).

### `TopGenerator.rb` (`lib/v_rtl_composer/operations/TopGenerator.rb`)

#### TopGenerator

This class implements the top module generation function (operation
class).

### `TopGeneratorConnectInfo.rb` (`lib/v_rtl_composer/operations/TopGeneratorConnectInfo.rb`)

#### TopGeneratorConnectInfo

This class handles connection information input in the top module
generation function (operation class). This class is not used directly;
it is wrapped in helper_method.rb.

### `helper_method.rb` (`lib/v_rtl_composer/helpers/helper_method.rb`)

It describes methods that wrap multiple class generation procedures to
make them easier to use (read).

### `library.rb` (`lib/v_rtl_composer/library.rb (compatibility shim; entrypoint is now lib/v_rtl_composer.rb)`)

This is a description that reads (require) all libraries.
