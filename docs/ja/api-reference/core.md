# Core API リファレンス

[English](../../api-reference/core.md) | **日本語**

* Copyright (c) 2017-2026 Junichiro Minamitani
* Supported by Verification Technology Inc.

[← ドキュメント目次へ戻る](../index.md) | [Operations & Helper API リファレンス →](./operations.md) | [RTL 対応仕様 →](../compatibility.md)

## クイックナビゲーション

[`RtlFile`](#rtlfile) | [`VerilogFile`](#verilogfile) | [`VhdlFile`](#vhdlfile) | [`VerilogLineReader`](#veriloglinereader) | [`VerilogObject`](#verilogobject) | [`VerilogModule`](#verilogmodule) | [`ModulePort`](#moduleport) | [`PortDeclaration`](#portdeclaration) | [`ModuleParameter`](#moduleparameter) | [`Instance`](#instance) | [`InstancePort`](#instanceport) | [`InstanceParameter`](#instanceparameter) | [`IntegerDeclaration`](#integerdeclaration) | [`GenvarDeclaration`](#genvardeclaration) | [`Reg`](#reg) | [`Wire`](#wire) | [`WireExpression`](#wireexpression) | [`Parameter`](#parameter) | [`LocalParam`](#localparam) | [`BitRangeBase`](#bitrangebase) | [`BitRangeDefinition`](#bitrangedefinition) | [`ArrayDefinition`](#arraydefinition) | [`Connection`](#connection) | [`ContinuousAssignment`](#continuousassignment) | [`Expression`](#expression) | [`UnaryOp`](#unaryop) | [`BinaryOp`](#binaryop) | [`ConditionalOp`](#conditionalop) | [`Parenthesis`](#parenthesis) | [`BitConcatenation`](#bitconcatenation) | [`NumberConstant`](#numberconstant) | [`VariableReference`](#variablereference) | [`FunctionCall`](#functioncall) | [`BitSelector`](#bitselector) | [`ElementSelector`](#elementselector) | [`LhsExpression`](#lhsexpression) | [`LhsVariable`](#lhsvariable) | [`LhsBitConcatenation`](#lhsbitconcatenation) | [`LhsBitSelector`](#lhsbitselector) | [`LhsElementSelector`](#lhselementselector)

- [Core ファイル・クラス全体説明](#core-ファイルクラス全体説明)

---

> **名前空間**: 本ドキュメントに記載されているすべてのコアクラス・モジュールは `module VRtlComposer` 配下に定義されています（例: `VRtlComposer::RtlFile`, `VRtlComposer::VerilogModule`）。プレフィックスを省略して利用したい場合は `include VRtlComposer` を記述してください。

一般的に使うと思われるメソッドのみを説明しており、内部のみで使っているメソッドは記載しておりません。

## RtlFile

RTLファイルの入出力を行なうクラスです。Verilog,VHDL,SystemCに対応しています。

### スタティック・メソッド

#### set_read_directory_path(dlist=nil)

read()でRTLファイルを読み込むときのディレクトリを配列で指定します。デフォルトは、["."]です。

#### set_write_directory(dir)

write()でのVerilog/VHDLファイル出力先ディレクトリを指定します。デフォルトは、カレントディレクトリです。

#### set_write_format_verilog

自動生成したモジュール名のファイル形式をVerilogに指定します。デフォルトはVerilogです。

#### set_write_format_vhdl

自動生成したモジュールのファイル形式をVHDLに指定します。

#### set_verilog_file_extensions(ext, ext,…)

read/writeでモジュール名のみが指定された時の拡張子を設定します。デフォルトは `".v"`, `".sv"`, `".vp"` です。ファイル出力時は1番最初の拡張子を使います。

#### set_vhdl_file_extensions(ext, ext,…)

read/writeでモジュール名のみが指定された時の拡張子を設定します。デフォルトは `".vhd"`, `".vhdl"` です。ファイル出力時は1番最初の拡張子を使います。

#### set_systemc_file_extensions(ext, ext,…)

readでモジュール名のみが指定された時の拡張子を設定します。デフォルトは `".sc"`, `".cpp"` です。ファイル出力時は1番最初の拡張子を使います。

#### read(fileName, *option)

Verilog,VHDL,SystemCファイルを構文解析して読み込みます。引数はファイル名の文字列です。ファイル名の末尾(拡張子)でVerilog/VHDL/SystemCのいずれであるかを判断します。読み込んだ結果は、いずれもVerilogModuleオブジェクトとなります。

##### 読み込みオプション

Verilogファイル読み込み時のオプションは、次を複数個指定可能です。(順不同)

###### :port_only

Verilog記述ファイルのmodule定義、parameter定義、port定義のみを構文解析して読み込みます。これら以外の部分は構文解析を行いませんので、どのような記述のファイルを読み込むことも可能です。defineやifdef等のcompiler
directiveは実行されます。read_port_only() と同じです。

###### :function

:port_only指定の時でも、関数定義(function～endfunction)記述を読み込みます。端子定義のビット幅の計算式に関数が使われている時に指定します。

###### :all_parameter

:port_only指定の時でも、モジュール引数として定義されているparameter以外の全てのparameter,
localparam文を読み込みます。関数定義の中で参照しているlocalparam等を読み込む時などに使用します。

###### :variable

:port_only指定の時でも、変数定義(reg, wire,
integer)記述を読み込みます。関数定義の中で参照している変数の宣言を読み込む時などに使用します。

VHDL ファイル読み込み時のオプションは次の通りです。

###### :port_only

VHDL記述ファイルのentity定義のみを構文解析して読み込みます。read_port_only()
と同じです。

###### :entity_only

VHDL記述ファイルのentity定義のみを構文解析して読み込みます。read_port_only()
と同じです。

#### read_port_only(fileName, *option)

Verilog,VHDL,SystemC記述ファイルの端子部分のみを構文解析して読み込みます。

#### write(moduleName, fileName=nil)

指定されたモジュールをRTLファイル出力します。ファイル名を省略した時は、モジュール名＋拡張子となります。読み込んだ時と同じ形式(Verilog,VHDL)で出力します。自動生成したモジュールの場合、set_write_format_*
で指定した形式(Verilog,VHDL)となります。

#### read_hierarchically(moduleName, hierLevel)

> **注記**: 本バージョンでは現在無効（コメントアウト）となっています。

指定されたモジュールを読み込み後、内部で使われているモジュールも階層的に読み込みます。(モジュールをトップとする記述全体を読み込みます)

hierLevel引数で指定した階層数のみ内部情報を読み込みします。hierLevel=1
を指定すると、トップ階層のみ全ての内部データを読み込み、2階層目は端子情報のみを読み込みます。

#### read_all(moduleName, hierLevel)

> **注記**: 本バージョンでは現在無効（コメントアウト）となっています。

read_hierarchically(moduleName, hierLevel)と同じです。

## VerilogFile

Verilogファイルの入出力を行なうクラスです。

### スタティック・メソッド

#### set_read_directory_path(dlist=nil)

read()でVerilog記述ファイルを読み込むときのディレクトリを配列で指定します。デフォルトは、["."]です。

#### set_write_directory(dir)

write()でのVerilogファイル出力先ディレクトリを指定します。デフォルトは、カレントディレクトリです。

#### set_extension(ext)

read/writeでモジュール名のみが指定された時の拡張子を設定します。デフォルトは `".vhd"` です。

#### read(fileName, *option)

Verilog記述ファイルを構文解析して読み込みます。引数はファイル名orモジュール名の文字列です。

解析可能な構文はモジュールの構成要素です。module～endmoduleブロック,port/変数宣言,assign文、moduleinstance文,alwaysブロック,generateブロック等で、戻り値は、それぞれに対応するオブジェクトです。

module～endmoduleブロックを読み込んだ時は、VerilogModuleのデータベース(Hash)に自動的に登録しますので、戻り値は無視しても構いません。(読み込み後に、VerilogModule.find()で検索可能です)

option は読み込みオプションです。(省略/複数個指定が可能です)

記述例：

```ruby
VerilogFile.read("ATOP", :port_only)
```

##### 読み込みオプション

Verilogファイル読み込み時のオプションは、次を複数個指定可能です。(順不同)

###### :port_only

Verilog記述ファイルのmodule定義、parameter定義、port定義のみを構文解析して読み込みます。これら以外の部分は構文解析を行いませんので、どのような記述のファイルを読み込むことも可能です。defineやifdef等のcompiler
directiveは実行されます。read_port_only() と同じです。

###### :function

:port_only指定の時でも、関数定義(function～endfunction)記述を読み込みます。端子定義のビット幅の計算式に関数が使われている時に指定します。

###### :all_parameter

:port_only指定の時でも、モジュール引数として定義されているparameter以外の全てのparameter,
localparam文を読み込みます。関数定義の中で参照しているlocalparam等を読み込む時などに使用します。

###### :variable

:port_only指定の時でも、変数定義(reg, wire,
integer)記述を読み込みます。関数定義の中で参照している変数の宣言を読み込む時などに使用します。

#### read_port_only(fileName, *option)

Verilog記述ファイルのmodule定義、parameter定義、port定義のみを構文解析して読み込みます。これら以外の部分は構文解析を行いませんので、どのような記述のファイルを読み込むことも可能です。defineやifdef等のcompiler
directiveは実行されます。

read()で、:port_onlyオプションを設定した場合と同じです。

option は読み込みオプションです。

記述例：

```ruby
VerilogFile.read_port_only("ATOP", :function, :all_parameter, :variable)
```

##### 読み込みオプション

Verilogファイル読み込み時のオプションは、次を複数個指定可能です。(順不同)

###### :function

関数定義(function～endfunction)記述を読み込みます。端子定義のビット幅の計算式に関数が使われている時に指定します。

###### :all_parameter

モジュール引数として定義されているparameter以外の全てのparameter,
localparam文を読み込みます。関数定義の中で参照しているlocalparam等を読み込む時などに使用します。

###### :variable

変数定義(reg, wire,
integer)記述を読み込みます。関数定義の中で参照している変数の宣言を読み込む時などに使用します。

#### write(moduleName, fileName=nil)

指定されたモジュールをVerilogファイル出力します。ファイル名を省略した時は、モジュール名＋拡張子となります。

#### read_hierarchically(moduleName)

> **注記**: 本バージョンでは現在無効（コメントアウト）となっています。

指定されたモジュールを読み込み後、内部で使われているモジュールも階層的に読み込みます。(モジュールをトップとする記述全体を読み込みます)

## VhdlFile

VHDLファイルの入出力を行なうクラスです。

### スタティック・メソッド

#### set_read_directory_path(dlist=nil)

read()でVHDL記述ファイルを読み込むときのディレクトリを配列で指定します。デフォルトは、["."]です。

#### set_write_directory(dir)

write()でのVHDLファイル出力先ディレクトリを指定します。デフォルトは、カレントディレクトリです。

#### set_extension(ext)

read/writeでモジュール名のみが指定された時の拡張子を設定します。デフォルトは `".vhd"` です。

#### read(fileName, *option)

VHDL記述ファイルを構文解析して読み込みます。引数はファイル名orモジュール名の文字列です。読み込んだ結果は、VerilogModuleオブジェクトとして保存されます。

##### 読み込みオプション

VHDLファイル読み込み時のオプションは、次を複数個指定可能です。(順不同)

###### :port_only

VHDL記述ファイルのentity定義のみを構文解析して読み込みます。これら以外の部分は構文解析を行いませんので、どのような記述のファイルを読み込むことも可能です。read_port_only()
と同じです。

###### :entity_only

:port_onlyと同じです。

#### read_port_only(fileName, *option)

VHDL記述ファイルのentity定義のみを構文解析して読み込みます。これら以外の部分は構文解析を行いませんので、どのような記述のファイルを読み込むことも可能です。read_port_only()
と同じです。read()で、:port_onlyオプションを設定した場合と同じです。

option は読み込みオプションです。

記述例)

#### write(moduleName, fileName=nil)

指定されたモジュールをVHDLファイル出力します。ファイル名を省略した時は、モジュール名＋拡張子となります。

#### read_hierarchically(moduleName)

> **注記**: 本バージョンでは現在無効（コメントアウト）となっています。

指定されたモジュールを読み込み後、内部で使われているモジュールも階層的に読み込みます。(モジュールをトップとする記述全体を読み込みます)

## VerilogLineReader

Verilogファイルの1行単位の入力を行うクラスです。コンパイル指示の実行も行います。

### スタティック・メソッド

#### define(macroString, expandString="")

マクロ定義を実行します。スクリプト中でファイル読み込み前にマクロ定義を行う場合に使用します。このメソッドで定義したマクロは、undefメソッドを実行するまで有効です。

次の記述は、

```ruby
VerilogLineReader.define("CLK_PERIOD", "5")
```

次と同じ内容になります。

```verilog
`define CLK_PERIOD 5
```

#### undef(macroName)

マクロ定義を削除します。スクリプト中でマクロ定義を削除する場合に使用します。

記述例：

```ruby
VerilogLineReader.undef("CLK_PERIOD")
```

## VerilogObject

Verilogのデータ構造を示す全てのクラスの基底クラスです。VerilogObjectを継承したクラスは全て次の特徴があります。

### コンストラクタ new(arg,arg,arg,,,)

オブジェクトを生成します。引数は可変で、それぞれの引数をadd()メソッドを使ってオブジェクトに追加します。つまり、次と

```ruby
obj = VerilogModule.new(A, B, C)
```

次は同じ結果になります。

```ruby
obj = VerilogModule.new
obj.add(A)
obj.add(B)
obj.add(C)
```

### add(arg) メソッド

add()メソッドにより、構成要素を追加することができます。

例：

```ruby
verilogModule.add(instance)
verilogModule.add(modulePort)
instance.add(instancePort)
```

**引数が文字列の場合は、オブジェクトの名前となります。**名前をつけられないクラスの場合は、NoMethodError例外が発生します。

引数が配列の場合は、配列要素それぞれを引数としてadd()を実行します。つまり、次と

```ruby
verilogModule.add([modulePort1, modulePort2, modulePort3])
```

次は同じ結果になります。

```ruby
verilogModule.add(modulePort1)
verilogModule.add(modulePort2)
verilogModule.add(modulePort3)
```

また、次のような記述も可能です。

```ruby
verilogModule.add(modulePort1).add(modulePort2).add(modulePort3)
```

対応できないadd引数の場合は、NoMethodError例外が発生します。

### remove(arg) メソッド

remove()メソッドにより、構成要素を削除することができます。ただし、add()できる全ての要素をremove()できるわけではありません。対応できないremove操作の場合は、NoMethodError例外が発生します。

### setName(name) メソッド

add(name)と同等です。

### name メソッド

オブジェクトの名前を返します。名前を持たないクラスでは、NoMethodError例外が発生します。

## VerilogModule

Verilog
HDLのmoduleを表すクラスです。Rubyの組込ライブラリにModuleクラスがあるので混同しないようにVerilogModuleの名前としています。

また、VHDLやSystemCを読み込んだ場合も、VerilogModuleオブジェクトとして扱われます。

### スタティック・メソッド

#### new(*args)

引数は、add()で追加できるものを複数個指定可能です。

#### findModuleByName(moduleFindPattern)

既に読み込み済みのVerilogModuleオブジェクトを検索して返します。引数は文字列or正規表現です。文字列の場合はVerilogModuleオブジェクトが戻り値となり、正規表現の場合は、配列(要素はVerilogModuleオブジェクト)が戻り値となります。find()と同じです。

#### find(moduleFindPattern)

findModuleByName()と同じです。

#### delete(moduleName)

内部データベースから指定されたVerilogModuleオブジェクトを削除します。

#### rename(moduleName,newModuleName)

指定したVerilogModuleオブジェクトの名前(module名)を変更します。

#### setOutputDeclarationInInputOrder(flag)

trueに設定すると、ファイル出力時に入力ファイルと同じ順番で行を出力します。デフォルトはfalseで、最初に変数宣言部分を出力します。TopGeneratorで生成する時は、falseに設定が必要です。(trueに設定するとwire宣言が後から出力されてしまうため)

#### setTreatAllParameterAsArgument(flag)

trueに設定すると、全てのparameterをmodule引数と見なします。デフォルトはfalseで、Verilog2001形式のparameter引数、もしくは、旧形式ではポートリストとポート宣言(input,outputで始まる部分)の間に存在するparameterのみをmodule引数と見なします。

### インスタンス・メソッド

#### add(arg)

オブジェクトに構成要素を追加します。追加できるものは次のとおりです。

- 文字列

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

引数が文字列の場合はモジュール名となります。重複する名前の場合は例外となります。

#### remove(arg)

オブジェクトから構成要素を削除します。

#### setName(moduleName)

モジュール名を変更します。内部データベース(Hash)に登録されている名前も更新します。VerilogModuleオブジェクトは、内部データベース(Hash)に登録されて名前が管理されているため、名前変更の場合はadd(name)よりも、setName(name)が推奨です。(VerilogModule.renameでもOKです)

#### name

モジュール名を返します。

#### portList

モジュールの端子の配列を返します。

#### parameterList

モジュールのparameter引数の配列を返します。

#### statementList

モジュールの本体の文(portList,parameterListを除く部分)の配列を返します。

#### findPortByName(findPattern, &getPattern)

モジュールの端子を検索して返します。

##### 引数

###### findPattern

端子の検索パターンを指定します。引数の種類は次のいずれかです。

- 文字列

- 正規表現

- VerilogObject継承クラス

- VerilogObjectArray継承クラス

- 配列(要素は文字列,正規表現,VerilogObject)

###### &getPattern

検索パターンを変更します。(findPattern引数がVerilogObject,VerilogObjectArrayの時を想定)

##### 戻り値

戻り値はModulePortオブジェクトか、それらの配列(引数が正規表現,配列,VerilogObjectArrayの場合)となります。

#### findInputPortByName(findPattern,&getPattern)

モジュールの入力端子を検索して返します。その他はfindPortByName()と同じです。

#### findOutputPortByName(findPattern,&getPattern)

モジュールの出力端子を検索して返します。その他はfindPortByName()と同じです。

#### findVariableByName(findPattern,getPattern=nil,&getObjName)

モジュール内の変数宣言を検索して返します。

##### 引数

###### findPattern

変数名の検索パターンを指定します。引数の種類は次のいずれかです。

- 文字列

- 正規表現

- VerilogObject継承クラス

- VerilogObjectArray継承クラス

- 配列(要素は文字列,正規表現,VerilogObject)

###### getPattern

getPatternブロックにより、検索パターンを変更できます。(findPattern引数がVerilogObject,VerilogObjectArrayの時を想定)

###### &getObjName

getObjNameブロックにより、検索対象オブジェクトの名前を変更できます。(wire/reg等の特定の型のみを検索対象にすることができます)

##### 戻り値

戻り値は変数宣言オブジェクトか、それらの配列(引数が正規表現,配列,VerilogObjectArrayの場合)となります。

##### 注意点

generateブロック内部で宣言されている変数はVerilogModuleオブジェクトからは検索できません。GenerateBlockオブジェクトのfindVariableByName()メソッドを使って検索します。

#### findNetByName(findPattern,&getPattern)

モジュール内の変数宣言を検索して返します。その他はfindVariableByName()と同じです。

#### findWireByName(findPattern,&getPattern)

モジュール内のwire宣言を検索して返します。その他はfindVariableByName()と同じです。

#### findRegByName(findPattern,&getPattern)

モジュール内のreg宣言を検索して返します。その他はfindVariableByName()と同じです。

#### findParameterByName(findPattern,&getPattern)

モジュール内のparameter,localpaam宣言を検索して返します。その他はfindVariableByName()と同じです。

#### findInstanceByName(findPattern,&getPattern)

モジュール内のインスタンスを検索して返します。

##### 引数

###### findPattern

インスタンス名の検索パターンを指定します。引数の種類は次のいずれかです。

- 文字列

- 正規表現

- VerilogObject継承クラス

- VerilogObjectArray継承クラス

- 配列(要素は文字列,正規表現,VerilogObject)

###### getPattern

getPatternブロックにより、検索パターンを変更できます。(findPattern引数がVerilogObject,VerilogObjectArrayの時を想定)

##### 戻り値

戻り値はInstanceオブジェクトか、それらの配列(引数が正規表現,配列,VerilogObjectArrayの場合)となります。

##### 注意点

generateブロック内部で宣言されているインスタンスはVerilogModuleオブジェクトからは検索できません。GenerateBlockオブジェクトのfindInstanceByName()メソッドを使って検索します。

#### findInstanceByModuleName(findPattern,&getPattern)

インスタンスをモジュール名で検索して返します。戻り値はInstanceオブジェクトの配列になります。その他はfindInstanceByName()と同じです。

#### findContinuousAssignmentByName(findPattern,&getPattern)

モジュール内のassign文を検索して返します。検索対象はassign文の左辺の文字列表現(ビット範囲等も含む)になります。

##### 引数

###### findPattern

assign文の検索パターンを指定します。引数の種類は次のいずれかです。

- 文字列

- 正規表現

- VerilogObject継承クラス

- VerilogObjectArray継承クラス

- 配列(要素は文字列,正規表現,VerilogObject)

###### getPattern

getPatternブロックにより、検索パターンを変更できます。(findPattern引数がVerilogObject,VerilogObjectArrayの時を想定)

##### 戻り値

戻り値はContinuousAssignmentオブジェクトか、それらの配列(引数が正規表現,配列,VerilogObjectArrayの場合)となります

##### 注意点

generateブロック内部で宣言されているassignはVerilogModuleオブジェクトからは検索できません。GenerateBlockオブジェクトのfindContinuousAssignmentByName()メソッドを使って検索します。

#### findAlwaysBlockByName(findPattern,&getPattern)

モジュール内のalwaysブロックを検索して返します。検索できるのは名前付きブロックのみです。(always文の直下のブロックのみ)

##### 引数

###### findPattern

alwaysブロックの検索パターンを指定します。引数の種類は次のいずれかです。

- 文字列

- 正規表現

- VerilogObject継承クラス

- VerilogObjectArray継承クラス

- 配列(要素は文字列,正規表現,VerilogObject)

###### getPattern

getPatternブロックにより、検索パターンを変更できます。(findPattern引数がVerilogObject,VerilogObjectArrayの時を想定)

##### 戻り値

戻り値はAlwaysBlockオブジェクトか、それらの配列(引数が正規表現,配列,VerilogObjectArrayの場合)となります

##### 注意点

generateブロック内部で宣言されているalwaysはVerilogModuleオブジェクトからは検索できません。GenerateBlockオブジェクトのfindAlwaysBlockByName()メソッドを使って検索します。

#### findFunctionByName(findPattern,&getPattern)

モジュール内のfunction宣言を検索して返します。

##### 引数

###### findPattern

function宣言の検索パターンを指定します。引数の種類は次のいずれかです。

- 文字列

- 正規表現

- VerilogObject継承クラス

- VerilogObjectArray継承クラス

- 配列(要素は文字列,正規表現,VerilogObject)

###### getPattern

getPatternブロックにより、検索パターンを変更できます。(findPattern引数がVerilogObject,VerilogObjectArrayの時を想定)

##### 戻り値

戻り値はFunctionBlockオブジェクトか、それらの配列(引数が正規表現,配列,VerilogObjectArrayの場合)となります。

##### 注意点

generateブロック内部で宣言されているfunctionはVerilogModuleオブジェクトからは検索できません。GenerateBlockオブジェクトのfindFunctionByName()メソッドを使って検索します。

#### findTaskByName(findPattern,&getPattern)

モジュール内のtask宣言を検索して返します。

##### 引数

###### findPattern

task宣言の検索パターンを指定します。引数の種類は次のいずれかです。

- 文字列

- 正規表現

- VerilogObject継承クラス

- VerilogObjectArray継承クラス

- 配列(要素は文字列,正規表現,VerilogObject)

###### getPattern

getPatternブロックにより、検索パターンを変更できます。(findPattern引数がVerilogObject,VerilogObjectArrayの時を想定)

##### 戻り値

戻り値はTaskBlockオブジェクトか、それらの配列(引数が正規表現,配列,VerilogObjectArrayの場合)となります。

##### 注意点

generateブロック内部で宣言されているtaskはVerilogModuleオブジェクトからは検索できません。GenerateBlockオブジェクトのfindTaskByName()メソッドを使って検索します。

#### setConstantValue(name,expr)

文字列で指定したparameter(またはlocalparam)に値を設定します。これは式の評価時にのみ影響を与えるもので、出力されるVerilogHDL記述には影響を与えません。通常はsetParameterValue()を使用してください。引数は次のとおりです。

- name = 文字列

- expr = 整数値

#### getConstantValueByName(name)

文字列で指定したparameter(またはlocalparam)の値を取得します。戻り値は整数になります。setConstantValueにより値を設定されていない場合は、HDL中のparameter(またはlocalparam)により定義された値が戻り値になります。もし、parameterとして定義されていない名前を指定すると例外が発生します。引数は次の通りです。

- name = 文字列

#### removeConstantValueByName(name)

文字列で指定したparameter(またはlocalparam)の値を削除します。評価時にのみ影響を与えるもので、出力されるVerilogHDL記述からはparameterは削除されません。

#### eachConstantValue(&block)

全ての定数(parameter,localparam,及び setParamterValue(),
setConstantValue()で設定した定数)を引数にしてブロックを実行します。ブロックに渡される引数は2個で、1番目が定数の名前、2番目が値(整数)となります。

#### setParameterValue(name,value)

parameterに値を設定します。これは式の評価時にのみ影響を与えるもので、出力されるVerilogHDL記述には影響を与えません。parameterの値を変更してモジュールの処理を行ないたい場合に使います。setConstantValue()との違いは、parameter名にParameterオブジェクトやModuleParameterオブジェクトが使える点と、値を設定したparameterを参照している他のparameterやlocalparamの値を再計算する点です。引数は次のとおりです。

- name = 文字列 or Parameter or ModuleParameter or InstanceParameter

- expr = 整数値

#### removeParameterValue(name)

parameterの値を削除します。評価時にのみ影響を与えるもので、出力されるVerilogHDL記述からはparameterは削除されません。引数は次の通りです。

- name = 文字列 or Parameter or ModuleParameter or InstanceParameter

#### evalEnv

モジュールの評価環境(EvalEnvironmentクラス)を返します。EvalEnvironmentオブジェクトには定義されている変数の情報、定数値の情報が含まれています。evalやbitWidth等の値を計算する時に引数として渡されます。

#### to_s

モジュールの文字列表現を返します。戻り値は、文字列の配列です。

#### link

インスタンスと、そのモジュール定義との対応付けを行ないます。インスタンスの端子のビット幅定義に式が使われていた場合、定数値に変換します。定数式でない場合は例外が発生します。

#### evalGenerateBlock

generateブロックを内部的に展開します。これは接続チェック等にのみ影響を与えるもので、出力されるVerilogHDL記述は変更されません。

#### build

linkとevalGenerateBlockを連続して実行します。connect実行前に、必ず実行する必要があります。

#### connect

接続情報を生成します。check実行前に、必ず実行する必要があります。

#### check

接続チェックを行ないます。

#### check_design

connectとcheckを連続して実行します。

#### generatedList

evalGeneratedBlockを実行した後の結果(展開された記述)を返します。戻り値は、VerilogObject継承クラスの配列です。

#### expandGeneratedBlock

generateブロックを展開します。VerilogHDL出力も変更されます。

#### netList

connectメソッドで生成した接続情報を返します。戻り値は、Connectionクラスの配列です。

#### findConnectionByName(findPattern,&getPattern)

接続情報を検索して返します。

findPatternは、文字列or正規表現or配列(要素は文字列or正規表現)で指定します。

戻り値は、Connectionクラスの配列です。

#### propergateGroup

インスタンスに設定したgroupを接続ネットに伝搬します。ModuleRefactoringクラスで使用する機能です。

#### clearGroup

インスタンスに設定したgroupを消去します。ModuleRefactoringクラスで使用する機能です。

#### findInstanceByGroup(groupNamePattern=/.*/)

group名でインスタンスを検索します。引数は文字列or正規表現です。ModuleRefactoringクラスで使用する機能です。

#### removeInstanceByGroup(groupNamePattern=/.*/)

group名でインスタンスを削除します。引数は文字列or正規表現です。ModuleRefactoringクラスで使用する機能です。

#### removeAllContent

モジュールの内部記述を全て削除して、インターフェースのみを残します。削除されないのは、parameter引数と端子定義のみです。

#### dup(newModuleName)

モジュールを別名(newModuleName)で複製します。

## ModulePort

モジュールの端子を表すクラスです。

### スタティック・メソッド

#### new(*args)

引数は、add()で追加できるものを複数個指定可能です。

### インスタンス・メソッド

#### add(arg)

オブジェクトに属性を追加します。追加できるものは次のとおりです。

- 文字列 = 端子名

- シンボル =
  設定できる値は、:input,:output,:inout,:wire,:reg,:signed,:integer

- BitRangeDefinition = ビット範囲定義クラス

#### name

端子名を返します。戻り値は文字列です。

#### direction

:input,:output,:inoutのいずれかの値を返します。戻り値はシンボル(Symbol)です。

#### signed

:signedもしくはnilを返します。戻り値はシンボル(Symbol)です。

#### varType

:reg,:wire,:integerもしくはnilを返します。戻り値はシンボル(Symbol)です。

#### bitRange

ビット範囲定義オブジェクトを返します。ビット範囲定義が存在しないとき(1bit幅の時)はnilを返します。

#### bitWidth(env=nil)

ビット幅を整数値で返します。引数は、定数式の評価環境(EvalEnvironment)で、nilの場合はModulePortが追加されているVerilogModuleの環境が使われます。VerilogModuleへの追加前にbitWidth()呼び出しで引数を指定しない場合はエラーとなります。

#### bitPattern(env=nil)

ビット幅をビットパターン(整数)で返します。戻り値は次の式で表せます。

2**ビット幅-1

#### validBitMask(env=nil)

有効ビット位置をビットマスク(整数)で返します。戻り値は次の式で表せます。

`(2 ** ビット幅 - 1) << LSB位置`

戻り値はビット位置左端がMSB・右端がLSBの時のみ有効です。

#### changeDirection

入出力方向を逆転します。入力(:input)の時は出力(:output)へ、出力(:output)の時は入力(:input)へ変更します。

#### setLeaveOpen

この端子をオープン(未接続)必須に設定します。設定すると接続チェックでもopenエラーを表示しません。また、接続が存在するとエラーになります。

#### leaveOpen?

オープン(未接続)必須かどうかの状態を返します。

#### to_s

VerilogHDL形式の文字列に変換します。ポート宣言形式となります。

## PortDeclaration

モジュールの端子宣言を表すクラスです。ModulePortクラスと同等に扱われますが、VerilogHDL形式で出力するときに、こちらはポート宣言部ではなく、モジュール記述の本体部分に出力されます。このクラスを使わず、ModulePortクラスを使用してください。

## ModuleParameter

モジュールの引数として使われるparameter宣言を表すクラスです。VerilogHDL出力では、ポート宣言の前に出力されます。(Verilog2001形式)引数として使わないparameterはParameterクラス(またはLocalParamクラス)を使います。

### スタティック・メソッド

#### new(*args)

引数は、add()で追加できるものを複数個指定可能です。

### インスタンス・メソッド

#### add(arg)

オブジェクトに属性を追加します。追加できるものは次のとおりです。

- 文字列 = parameter名

- BitRangeDefinition = ビット範囲定義

- Expression = 右辺の定数式を表すクラス(Expression継承クラス)

#### name

parameter名の文字列を返します。

#### expression

右辺の定数式を返します。戻り値はExpressionの継承クラスです。

#### bitWidth(env=nil)

ビット幅を整数値で返します。引数は、定数式の評価環境(EvalEnvironment)で、nilの場合はModuleParameterが追加されているVerilogModuleの環境が使われます。

VerilogModuleへの追加前にbitWidth()呼び出しで引数を指定しない場合はエラーとなります。

#### bitPattern(env=nil)

ビット幅をビットパターン(整数)で返します。戻り値は次の式で表せます。

2**ビット幅-1

#### validBitMask(env=nil)

有効ビット位置をビットマスク(整数)で返します。戻り値は次の式で表せます。

`(2 ** ビット幅 - 1) << LSB位置`

戻り値はビット位置左端がMSB・右端がLSBの時のみ有効です。

#### to_s

VerilogHDL形式の文字列に変換します。parameter宣言形式となります。

## Instance

モジュール・インスタンスを表すクラスです。

### スタティック・メソッド

#### new(moduleName,instanceName=nil)

##### moduleName

モジュール名を指定します。引数は、文字列またはVerilogModuleオブジェクトです。

引数がVerilogModuleの場合は、モジュール定義を参照し、InstancePortが自動的に追加されます。

##### instanceName

インスタンス名を指定します。

### インスタンス・メソッド

#### add(arg)

オブジェクトに属性や構成要素を追加します。追加できるものは次のとおりです。

- 文字列 = インスタンス名

- VerilogModule =
  モジュール名を指定します。同時にモジュール定義に存在する端子に対応するInstancePortが自動生成されます。

- InstancePort = インスタンスの端子を追加します。

- InstanceParameter = parameter引数を追加します。(parameter再定義)

#### remove(arg)

属性を削除します。ただし、add()できる全ての要素をremove()できるわけではありません。対応できないremove操作の場合は、NoMethodError例外が発生します。

#### name

インスタンス名を返します

#### moduleName

モジュール名を返します。

#### moduleRef

モジュール定義(VerilogModuleオブジェクト)を返します。

#### setModuleRef(moduleName)

モジュール定義を設定します。引数は文字列(モジュール名)もしくはVerilogModuleオブジェクトです。

#### portList

インスタンスの端子の配列を返します。

#### findPortByName(findPattern,&getPattern)

インスタンスの端子を検索して返します。

##### 引数

###### findPattern

端子の検索パターンを指定します。引数の種類は次のいずれかです。

- 文字列

- 正規表現

- VerilogObject継承クラス

- VerilogObjectArray継承クラス

- 配列(要素は文字列,正規表現,VerilogObject)

###### &getPattern

検索パターンを変更します。(findPattern引数がVerilogObject,VerilogObjectArrayの時を想定)

##### 戻り値

戻り値はInstancePortオブジェクトか、それらの配列(引数が正規表現,配列,VerilogObjectArrayの場合)となります。

#### findInputPortByName(findPattern,&getPattern)

入力端子だけを検索して返します。その他はfindPortByName()と同じです。

#### findOutputPortByName(findPattern,&getPattern)

出力端子だけを検索して返します。その他はfindPortByName()と同じです。

#### findOpenPortByName(findPattern,&getPattern)

未接続の端子だけを検索して返します。setLeaveOpenが設定されている端子は対象外です。その他はfindPortByName()と同じです。

#### findOpenInputPortByName(findPattern,&getPattern)

入力端子のうち、未接続の端子だけを検索して返します。setLeaveOpenが設定されている端子は対象外です。その他はfindPortByName()と同じです。

#### parameterList

インスタンスのparameter引数の配列を返します。

#### findParameterByName(findPattern,&getPattern)

インスタンスのparameter引数を検索して返します。

#### eachParameterValue(&block)

インスタンスが持つ全てのparameterの名前と値を引数としてブロックを実行します。モジュール内のparameter,localparamと、インスタンスに設定したInstanceParameterが対象になります。ブロックに渡される引数は2個で、1番目がparameterの名前、2番目が値となります。

#### to_s

VerilogHDL形式に変換します。戻り値は文字列の配列です。

#### evalEnv

インスタンスの評価環境(EvalEnvironmentクラス)を返します。EvalEnvironmentオブジェクトには定義されている変数の情報、定数値の情報が含まれています。インスタンスの評価環境にはparameter引数の値が登録されており、インスタンスの端子のビット幅を計算する為に使われます。

#### link

module定義を検索して、port対応情報、parameter対応情報を生成します。InstancePortの定数化も行ないます。

#### check

portやparameterがmodule定義と一致しているかどうかをチェックします。

#### createVerilogModule(moduleName=nil)

VerlogModuleオブジェクトを生成します。戻り値は生成されたVerilogModuleオブジェクトです。生成されたVerilogModuleオブジェクトには、Port定義とparameter定義のみが存在します。

#### setGroup(group)

インスタンスにグループ名を文字列で設定します。ModuleRefactoringクラスで使用する機能です。グループ名はインスタンスを移動する時の目印として使われます。

#### group

インスタンスに設定されているグループ名を返します。戻り値は文字列またはnilです。ModuleRefactoringクラスで使用する機能です。

## InstancePort

インスタンスの端子を表すクラスです。

### スタティック・メソッド

#### new(*args)

引数は、add()で追加できるものを複数個指定可能です。

### インスタンス・メソッド

#### add(arg)

オブジェクトに属性や構成要素を追加します。追加できるものは次のとおりです。

- 文字列 = 端子名

- Expression = 端子に接続する式(Expression継承クラス)を設定します。

- LhsExpression =
  端子に接続する代入式(LhsExpression継承クラス)を設定します。

- ModulePort =
  モジュール端子定義から属性(名前,入出力方向,ビット範囲定義)をコピーします。

- シンボル = :input,:output,:inoutを設定します。

- BitRangeDefinition = ビット範囲定義を設定します。

#### name

端子名を返します。

#### direction

入出力方向を表す値(:input,:outputor:inout)を返します。

#### bitRange

ビット範囲定義オブジェクト(BitRangeDefinitionクラス)を返します。

#### to_s

VerilogHDL形式に変換します。戻り値の文字列には、入出力方向やビット範囲定義は含まれません。

#### bitWidth(env=nil)

ビット幅を整数値で返します。引数は、定数式の評価環境(EvalEnvironment)で、nilの場合はInstancePortが追加されているInstanceの環境が使われます。Instanceへの追加前にbitWidth()呼び出しで引数を指定しない場合はエラーとなります。

#### expression

接続している式(Expression継承クラスまたはLhsExpression継承クラス)を返します。

#### dup

InstancePortオブジェクトを生成して返します。

#### link

ModulePort定義を参照し、入出力方向とビット範囲定義をコピーします。もし、出力端子(:output)で、接続が式(Expression継承クラス)であれば左辺式(LhsExpression継承クラス,代入可能式)に変換します。ビット範囲定義が存在すれば、定数式を定数値に変換します。

#### changeDirection

入出力方向を逆転します。入力(:input)の時は出力(:output)へ、出力(:output)の時は入力(:input)へ変更します。

#### connectedNet

端子に接続している変数(ネット)を配列にして返します。端子への接続が式の場合、式に使われている全ての変数が配列の要素として含まれます。変数の型は参照(VariableReference)、代入(LhsVariable)のいずれです。

#### setLeaveOpen

この端子をオープン(未接続)必須に設定します。設定すると接続チェックでもopenエラーを表示しません。また、接続が存在するとエラーになります。

#### leaveOpen?

オープン(未接続)必須かどうかの状態を返します。

## InstanceParameter

インスタンスのparameter引数を表すクラスです。

### スタティック・メソッド

#### new(*args)

引数は、add()で追加できるものを複数個指定可能です。

### インスタンス・メソッド

#### add(arg)

オブジェクトに属性や構成要素を追加します。追加できるものは次のとおりです。

- 文字列 = parameter名を設定する

- Expression = 定数式(Expression継承クラス)を設定する

- Parameter = parameterオブジェクトから名前と定数式をコピーする

- BitRangeDefinition = ビット範囲定義式を追加する

#### name

parameter名を返します。

#### expression

定数式オブジェクト(Expression継承クラス)を返します。

#### to_s

VerilogHDL形式の文字列を返します。

## IntegerDeclaration

integer変数宣言を表すクラスです。

### スタティック・メソッド

#### new(*args)

引数は、add()で追加できるものを複数個指定可能です。

### インスタンス・メソッド

#### add(arg)

オブジェクトに属性や構成要素を追加します。追加できるものは次のとおりです。

- 文字列 = 変数名

- ArrayDefinition = 配列定義

#### bitWidth(env=nil)

ビット幅を整数値で返します。戻り値は32の固定値です。

#### bitPattern(env=nil)

ビット幅をビットパターン(整数)で返します。戻り値は2**32-1の固定値です。

#### validBitMask(env=nil)

有効ビット位置をビットマスク(整数)で返します。戻り値は2**32-1の固定値です。

#### to_s

VerilogHDL形式の文字列(integer変数宣言)を返します。

## GenvarDeclaration

genvar変数宣言を表すクラスです。

### スタティック・メソッド

#### new(*args)

引数は、add()で追加できるものを複数個指定可能です。

### インスタンス・メソッド

#### add(arg)

オブジェクトに属性や構成要素を追加します。追加できるものは次のとおりです。

- 文字列 = 変数名

- ArrayDefinition = 配列定義

#### bitWidth(env=nil)

ビット幅を整数値で返します。戻り値は32の固定値です。

#### bitPattern(env=nil)

ビット幅をビットパターン(整数)で返します。戻り値は2**32-1の固定値です。

#### validBitMask(env=nil)

有効ビット位置をビットマスク(整数)で返します。戻り値は2**32-1の固定値です。

#### to_s

VerilogHDL形式の文字列(integer変数宣言)を返します。

## Reg

reg変数宣言を表すクラスです。

### スタティック・メソッド

#### new(*args)

引数は、add()で追加できるものを複数個指定可能です。

### インスタンス・メソッド

#### add(arg)

オブジェクトに属性や構成要素を追加します。追加できるものは次のとおりです。

- 文字列 = 変数名

- BitRangeDefinition = ビット範囲定義

- ArrayDefinition = 配列定義

#### bitRange

ビット範囲定義(BitRangeDefinitionクラス)を返します

#### signed

:signedもしくはnilを返します。

#### dup

複製したオブジェクトを返します。

#### bitWidth(env=nil)

ビット幅を整数値で返します。引数は、定数式の評価環境(EvalEnvironment)で、nilの場合はRegが追加されているVerilogModuleの環境が使われます。VerilogModuleへの追加前にbitWidth()呼び出しで引数を指定しない場合はエラーとなります。

#### bitPattern(env=nil)

ビット幅をビットパターン(整数)で返します。戻り値は次の式で表せます。

2**ビット幅-1

#### validBitMask(env=nil)

有効ビット位置をビットマスク(整数)で返します。戻り値は次の式で表せます。

`(2 ** ビット幅 - 1) << LSB位置`

戻り値はビット位置左端がMSB・右端がLSBの時のみ有効です。

## Wire

wire変数宣言を表すクラスです。

### スタティック・メソッド

#### new(*args)

引数は、add()で追加できるものを複数個指定可能です。

### インスタンス・メソッド

#### add(arg)

オブジェクトに属性や構成要素を追加します。追加できるものは次のとおりです。

- 文字列 = 変数名

- BitRangeDefinition = ビット範囲定義

- ArrayDefinition = 配列定義

#### bitRange

ビット範囲定義(BitRangeDefinitionクラス)を返します

#### signed

:signedもしくはnilを返します。

#### expression

wire文に式(assign文相当)が存在している時に、式(WireExpressionクラス)を返します。

#### dup

複製したオブジェクトを返します。

#### bitWidth(env=nil)

ビット幅を整数値で返します。引数は、定数式の評価環境(EvalEnvironment)で、nilの場合はWireが追加されているVerilogModuleの環境が使われます。VerilogModuleへの追加前にbitWidth()呼び出しで引数を指定しない場合はエラーとなります。

#### bitPattern(env=nil)

ビット幅をビットパターン(整数)で返します。戻り値は次の式で表せます。

2**ビット幅-1

#### validBitMask(env=nil)

有効ビット位置をビットマスク(整数)で返します。戻り値は次の式で表せます。

`(2 ** ビット幅 - 1) << LSB位置`

戻り値はビット位置左端がMSB・右端がLSBの時のみ有効です。

## WireExpression

wire宣言に存在する式を表すクラスです。

### スタティック・メソッド

#### new(*args)

引数は、add()で追加できるものを複数個指定可能です。

### インスタンス・メソッド

#### add(arg)

オブジェクトに属性や構成要素を追加します。追加できるものは次のとおりです。

- Expression継承クラス

## Parameter

module内で使われるparameter宣言を表すクラスです。VerilogHDL出力では、module本体記述部分に出力されます。

### スタティック・メソッド

#### new(*args)

引数は、add()で追加できるものを複数個指定可能です。

### インスタンス・メソッド

#### add(arg)

オブジェクトに属性を追加します。追加できるものは次のとおりです。

- 文字列 = parameter名

- BitRangeDefinition = ビット範囲定義

- Expression = 右辺の定数式(Expression継承クラス)

#### name

parameter名の文字列を返します。

#### expression

右辺の定数式を返します。戻り値はExpressionの継承クラスです。

#### bitWidth(env=nil)

ビット幅を整数値で返します。引数は、定数式の評価環境(EvalEnvironment)で、nilの場合はParameterが追加されているVerilogModuleの環境が使われます。VerilogModuleへの追加前にbitWidth()呼び出しで引数を指定しない場合はエラーとなります。

#### bitPattern(env=nil)

ビット幅をビットパターン(整数)で返します。戻り値は次の式で表せます。

2**ビット幅-1

#### validBitMask(env=nil)

有効ビット位置をビットマスク(整数)で返します。戻り値は次の式で表せます。

`(2 ** ビット幅 - 1) << LSB位置`

戻り値はビット位置左端がMSB・右端がLSBの時のみ有効です。

#### to_s

VerilogHDL形式の文字列に変換します。parameter宣言形式となります。

## LocalParam

localparam宣言を表すクラスです。メソッドはParameterクラスと同じです。

## BitRangeBase

ビット範囲や配列範囲等を表すモジュールです。BitRangeDefinition,ArrayDefinition,BitSelector,ElementSelector,LhsBitSelector,LhsElementSelectorクラスの共通メソッドを定義しています。

## BitRangeDefinition

変数やポート宣言のビット幅定義を表すクラスです。メソッド記述はBitRangeBaseに記述しています。

### スタティック・メソッド

#### new(*args)

引数は、add()で追加できるものを複数個指定可能です。

### インスタンス・メソッド

#### add(arg)

オブジェクトに属性を追加します。追加できるものは次のとおりです。

- Expression継承クラス =
  ビット範囲の定数式。1回目の追加が左端位置、2回目の追加が右端位置になります。

- シンボル = :":" or :"+:" or :"-:"のいずれか

#### to_s

文字列形式を返します。

#### toConstant(env)

定数式を定数値へ変換します。

- env=定数式の評価環境(EvalEnvironment)

#### bitWidth(env)

ビット幅を整数値で返します。引数は、定数式の評価環境(EvalEnvironment)です。

#### bitPattern(env=nil)

ビット幅をビットパターン(整数)で返します。戻り値は次の式で表せます。

2**ビット幅-1

#### validBitMask(env=nil)

有効ビット位置をビットマスク(整数)で返します。戻り値は次の式で表せます。

`(2 ** ビット幅 - 1) << LSB位置`

戻り値はビット位置左端がMSB・右端がLSBの時のみ有効です。

## ArrayDefinition

配列の定義を表すクラスです。メソッドはBitRangeBaseに記述しています。

### スタティック・メソッド

#### new(*args)

引数は、add()で追加できるものを複数個指定可能です。

### インスタンス・メソッド

#### add(arg)

オブジェクトに属性を追加します。追加できるものは次のとおりです。

- Expression継承クラス =
  配列範囲の定数式。1回目の追加が左端位置、2回目の追加が右端位置になります。

- シンボル = :":" or :"+:" or :"-:"のいずれか

#### to_s

文字列形式を返します。

#### toConstant(env)

定数式を定数値へ変換します。

- env=定数式の評価環境(EvalEnvironment)

#### bitWidth(env)

ビット幅を整数値で返します。引数は、定数式の評価環境(EvalEnvironment)です。

#### bitPattern(env=nil)

ビット幅をビットパターン(整数)で返します。戻り値は次の式で表せます。

2**ビット幅-1

#### validBitMask(env=nil)

有効ビット位置をビットマスク(整数)で返します。戻り値は次の式で表せます。

`(2 ** ビット幅 - 1) << LSB位置`

戻り値はビット位置左端がMSB・右端がLSBの時のみ有効です。

## Connection

接続情報を表すクラスです。VerilogModuleのconnectメソッドにより生成され、checkメソッドにより内部で使用しているため、通常は直接使うことはありません。ModuleRefactoringクラスのようにネットを分割する処理が必要な場合は、このクラスのオブジェクトを直接操作して、ネット分割等のメソッドを呼び出す必要があります。

## ContinuousAssignment

assign文を表すクラスです。

### スタティック・メソッド

#### new(*args)

引数は、add()で追加できるものを複数個指定可能です。

### インスタンス・メソッド

#### add(arg)

オブジェクトに構成要素を追加します。追加できるものは次のとおりです。

- LhsExpression継承クラス = 左辺式(代入可能式)

- Expression継承クラス = 右辺式

#### expand(env)

generateブロックの展開処理を行ないます

#### to_s

VerilogHDL形式(文字列)に変換します。

## Expression

演算式を表すクラスの基底クラスです。

## UnaryOp

単項演算を表すクラスです。

### スタティック・メソッド

#### new(*args)

引数は、add()で追加できるものを複数個指定可能です。

### インスタンス・メソッド

#### add(arg)

オブジェクトに構成要素を追加します。追加できるものは次のとおりです。

- シンボル = 演算子

- Expression継承クラス = 演算対象のクラス

#### bitWidth(env)

ビット幅を整数値で返します。引数は、定数式の評価環境(EvalEnvironment)です。

#### eval(env)

式を評価して整数値を返します。定数式でない場合はエラーとなります。

#### expand(env)

generateブロックの展開処理を行ないます。定数式の場合は縮退した結果(NumberConstant)を返します。定数式でない場合は式をそのまま返します。

#### to_s

VerilogHDL形式(文字列)に変換します。

#### connectedNet

演算式の中の変数参照の配列を返します。

## BinaryOp

二項演算を表すクラスです。

### スタティック・メソッド

#### new(*args)

引数は、add()で追加できるものを複数個指定可能です。

### インスタンス・メソッド

#### add(arg)

オブジェクトに構成要素を追加します。追加できるものは次のとおりです。

- シンボル = 演算子

- Expression継承クラス =
  演算対象のクラス。表記順に追加する必要があります。

#### bitWidth(env)

ビット幅を整数値で返します。引数は、定数式の評価環境(EvalEnvironment)です。

#### eval(env)

式を評価して整数値を返します。定数式でない場合はエラーとなります。

#### expand(env)

generateブロックの展開処理を行ないます。定数式の場合は縮退した結果(NumberConstant)を返します。定数式でない場合は式をそのまま返します。

#### to_s

VerilogHDL形式(文字列)に変換します。

#### connectedNet

演算式の中の変数参照の配列を返します。

## ConditionalOp

条件演算(三項演算)を表すクラスです。

### スタティック・メソッド

#### new(*args)

引数は、add()で追加できるものを複数個指定可能です。

- Expression継承クラス=演算対象のクラス。表記順に追加する必要があります。

### インスタンス・メソッド

#### add(arg)

オブジェクトに構成要素を追加します。追加できるものは次のとおりです。

#### bitWidth(env)

ビット幅を整数値で返します。引数は、定数式の評価環境(EvalEnvironment)です。

#### eval(env)

式を評価して整数値を返します。定数式でない場合はエラーとなります。

#### expand(env)

generateブロックの展開処理を行ないます。定数式の場合は縮退した結果(NumberConstant)を返します。定数式でない場合は式をそのまま返します。

#### to_s

VerilogHDL形式(文字列)に変換します。

#### connectedNet

演算式の中の変数参照の配列を返します。

## Parenthesis

括弧を表すクラスです。

### スタティック・メソッド

#### new(*args)

引数は、add()で追加できるものを複数個指定可能です。

### インスタンス・メソッド

#### add(arg)

オブジェクトに構成要素を追加します。追加できるものは次のとおりです。

- Expression継承クラス=演算対象のクラス

#### bitWidth(env)

ビット幅を整数値で返します。引数は、定数式の評価環境(EvalEnvironment)です。

#### eval(env)

式を評価して整数値を返します。定数式でない場合はエラーとなります。

#### expand(env)

generateブロックの展開処理を行ないます。定数式の場合は縮退した結果(NumberConstant)を返します。定数式でない場合は式をそのまま返します。

#### to_s

VerilogHDL形式(文字列)に変換します。

#### connectedNet

演算式の中の変数参照の配列を返します。

## BitConcatenation

ビット連結を表すクラスです。

### スタティック・メソッド

#### new(*args)

引数は、add()で追加できるものを複数個指定可能です。

### インスタンス・メソッド

#### add(arg)

オブジェクトに構成要素を追加します。追加できるものは次のとおりです。

- Expression継承クラス = 演算対象のクラス

- RepeatedBitConcatenationElementクラス = 繰り返し記述(ex.32{1'b0})

#### to_s

VerilogHDL形式(文字列)に変換します。

#### bitWidth(env)

ビット幅を整数値で返します。引数は、定数式の評価環境(EvalEnvironment)です。

#### eval(env)

式を評価して整数値を返します。定数式でない場合はエラーとなります。

#### expand(env)

generateブロックの展開処理を行ないます。定数式の場合は縮退した結果(NumberConstant)を返します。定数式でない場合は式をそのまま返します。

#### connectedNet

演算式の中の変数参照の配列を返します。

## NumberConstant

数値定数を表すクラスです。

### スタティック・メソッド

#### new(*args)

引数は、add()で追加できるものを複数個指定可能です。

### インスタンス・メソッド

#### add(arg)

オブジェクトに構成要素を追加します。追加できるものは次のとおりです。

- 整数値

#### bitWidth(env)

ビット幅を整数値で返します。引数は、定数式の評価環境(EvalEnvironment)です。

#### eval(env)

式を評価して整数値を返します。

#### expand(env)

generateブロックの展開処理を行ないます。自分自身をそのまま返します。

#### to_s

VerilogHDL形式(文字列)に変換します。

## VariableReference

変数参照を表すクラスです。

### スタティック・メソッド

#### new(*args)

引数は、add()で追加できるものを複数個指定可能です。

### インスタンス・メソッド

#### add(arg)

オブジェクトに構成要素を追加します。追加できるものは次のとおりです。

- 文字列 = 変数名

- BitSelector = ビットの選択

- ElementSelector = 配列の要素選択

#### name

変数名を返します

#### variable_definition(env)

変数定義を返します。引数は、定数式の評価環境(EvalEnvironment)です。

#### bitWidth(env)

ビット幅を整数値で返します。引数は、定数式の評価環境(EvalEnvironment)です。ビット選択(BitSelector)が存在すれば、そのビット幅を、存在しなければ変数宣言のビット幅を返します。

#### validBitMask(env)

有効ビット位置をビットマスク(整数)で返します。戻り値は次の式で表せます。

`(2 ** ビット幅 - 1) << LSB位置`

戻り値はビット位置左端がMSB・右端がLSBの時のみ有効です。

#### eval(env)

定数(parameter,localparam)の時に整数値を返します。parameter,localparam以外でeval()を呼びだすとエラーになります。

#### expand(env)

generateブロックの展開処理を行ないます。parameter,localparamの場合、定数値(NumberConstant)オブジェクトを生成して返します。parameter,localparam以外の時は自分自身(self)を返します。

#### to_s

VerilogHDL形式(文字列)に変換します。

## FunctionCall

関数呼び出しを表すクラスです。

### スタティック・メソッド

#### new(*args)

引数は、add()で追加できるものを複数個指定可能です。

### インスタンス・メソッド

#### add(arg)

オブジェクトに構成要素を追加します。追加できるものは次のとおりです。

- 文字列 = 関数名

- Expression継承クラス = 引数

#### name

関数名を返します

#### variable_definition(env)

関数定義を返します。引数は、定数式の評価環境(EvalEnvironment)です。

#### to_s

VerilogHDL形式(文字列)に変換します。

#### bitWidth(env)

戻り値のビット幅を整数値で返します。引数は、定数式の評価環境(EvalEnvironment)です。

#### eval(env)

関数値を計算して整数値を返します。結果が定数でない場合はエラーになります。

#### expand(env)

generateブロックの展開処理を行ないます。結果が定数の場合、定数値(NumberConstant)オブジェクトを生成して返します。定数式でない場合は、自分自身(self)を返します。

## BitSelector

変数のビット選択を表すクラスです。メソッドはBitRangeBaseに記述しています。

### スタティック・メソッド

#### new(*args)

引数は、add()で追加できるものを複数個指定可能です。

### インスタンス・メソッド

#### add(arg)

オブジェクトに属性を追加します。追加できるものは次のとおりです。

- Expression継承クラス =
  ビット範囲の定数式。1回目の追加が左端位置、2回目の追加が右端位置になります。

- シンボル = :":" or :"+:" or :"-:"のいずれか

#### to_s

文字列形式を返します。

#### toConstant(env)

定数式を定数値へ変換します。

- env=定数式の評価環境(EvalEnvironment)

#### bitWidth(env)

ビット幅を整数値で返します。引数は、定数式の評価環境(EvalEnvironment)です。

#### bitPattern(env=nil)

ビット幅をビットパターン(整数)で返します。戻り値は次の式で表せます。

2**ビット幅-1

#### validBitMask(env=nil)

有効ビット位置をビットマスク(整数)で返します。戻り値は次の式で表せます。

`(2 ** ビット幅 - 1) << LSB位置`

戻り値はビット位置左端がMSB・右端がLSBの時のみ有効です。

## ElementSelector

配列の要素を表すクラスです。メソッド記述はBitRangeBaseに記述しています。

### スタティック・メソッド

#### new(*args)

引数は、add()で追加できるものを複数個指定可能です。

### インスタンス・メソッド

#### add(arg)

オブジェクトに属性を追加します。追加できるものは次のとおりです。

- Expression継承クラス=配列要素の選択式

#### to_s

文字列形式を返します。

#### toConstant(env)

定数式を定数値へ変換します。

- env=定数式の評価環境(EvalEnvironment)

#### bitWidth(env)

ビット幅を整数値で返します。引数は、定数式の評価環境(EvalEnvironment)です。

#### bitPattern(env=nil)

ビット幅をビットパターン(整数)で返します。戻り値は次の式で表せます。

2**ビット幅-1

#### validBitMask(env=nil)

有効ビット位置をビットマスク(整数)で返します。戻り値は次の式で表せます。

`(2 ** ビット幅 - 1) << LSB位置`

戻り値はビット位置左端がMSB・右端がLSBの時のみ有効です。

## LhsExpression

左辺式(代入可能式)を表すクラスの基底クラスです。

### スタティック・メソッド

#### convert(expr)

引数の式(Expression継承クラス=右辺式)を左辺式オブジェクトに変換した結果を返します。変換できない式の場合はエラーとなります。

## LhsVariable

代入文の左辺の変数を表すクラスです。

### スタティック・メソッド

#### new(*args)

引数は、add()で追加できるものを複数個指定可能です。

### インスタンス・メソッド

#### add(arg)

オブジェクトに属性を追加します。追加できるものは次のとおりです。

- 文字列 = 変数名

- LhsBitSelector = 代入先のビット位置

- LhsElementSelector = 代入先の配列要素位置

#### name

変数名を返します。

#### to_s

VerilogHDLの文字列形式を返します。

#### bitSelector

ビット位置オブジェクトを返します。

#### bitWidth(env)

ビット幅を整数値で返します。引数は、定数式の評価環境(EvalEnvironment)です。ビット選択(BitSelector)が存在すれば、そのビット幅を、存在しなければ変数宣言のビット幅を返します。

#### validBitMask(env)

有効ビット位置をビットマスク(整数)で返します。戻り値は次の式で表せます。

`(2 ** ビット幅 - 1) << LSB位置`

戻り値はビット位置左端がMSB・右端がLSBの時のみ有効です。

#### expand(env)

generateブロックの展開処理を行ないます。自分自身(self)を返します。

#### to_s

VerilogHDL形式(文字列)に変換します。

## LhsBitConcatenation

代入文の左辺のビット連結を表すクラスです。

### スタティック・メソッド

#### new(*args)

引数は、add()で追加できるものを複数個指定可能です。

### インスタンス・メソッド

#### add(arg)

オブジェクトに属性を追加します。追加できるものは次のとおりです。

- LhsVariable=代入先の変数

#### to_s

VerilogHDL形式(文字列)に変換します。

#### bitWidth(env)

ビット幅を整数値で返します。引数は、定数式の評価環境(EvalEnvironment)です。

#### validBitMask(env)

有効ビット位置をビットマスク(整数)で返します。戻り値は次の式で表せます。

`(2 ** ビット幅 - 1) << LSB位置`

戻り値はビット位置左端がMSB・右端がLSBの時のみ有効です。

#### expand(env)

generateブロックの展開処理を行ないます。自分自身(self)を返します。

#### connectedNet

演算式の中の代入先変数の配列を返します。

## LhsBitSelector

変数の代入先ビット選択を表すクラスです。メソッドはBitRangeBaseに記述しています。

### スタティック・メソッド

#### new(*args)

引数は、add()で追加できるものを複数個指定可能です。

### インスタンス・メソッド

#### add(arg)

オブジェクトに属性を追加します。追加できるものは次のとおりです。

- Expression継承クラス =
  ビット範囲の定数式。1回目の追加が左端位置、2回目の追加が右端位置になります。

- シンボル = :":" or :"+: "or :"-:"のいずれか

#### to_s

文字列形式を返します。

#### toConstant(env)

定数式を定数値へ変換します。

env=定数式の評価環境(EvalEnvironment)

#### bitWidth(env)

ビット幅を整数値で返します。引数は、定数式の評価環境(EvalEnvironment)です。

#### bitPattern(env=nil)

ビット幅をビットパターン(整数)で返します。戻り値は次の式で表せます。

2**ビット幅-1

#### validBitMask(env=nil)

有効ビット位置をビットマスク(整数)で返します。戻り値は次の式で表せます。

`(2 ** ビット幅 - 1) << LSB位置`

戻り値はビット位置左端がMSB・右端がLSBの時のみ有効です。

## LhsElementSelector

配列要素の代入先を表すクラスです。メソッドはBitRangeBaseに記述しています。

### スタティック・メソッド

#### new(*args)

引数は、add()で追加できるものを複数個指定可能です。

### インスタンス・メソッド

#### add(arg)

オブジェクトに属性を追加します。追加できるものは次のとおりです。

- Expression継承クラス=配列要素の選択式

#### to_s

文字列形式を返します。

#### toConstant(env)

定数式を定数値へ変換します。

- env=定数式の評価環境(EvalEnvironment)

#### bitWidth(env)

ビット幅を整数値で返します。引数は、定数式の評価環境(EvalEnvironment)です。

#### bitPattern(env=nil)

ビット幅をビットパターン(整数)で返します。戻り値は次の式で表せます。

2**ビット幅-1

#### validBitMask(env=nil)

有効ビット位置をビットマスク(整数)で返します。戻り値は次の式で表せます。

`(2 ** ビット幅 - 1) << LSB位置`

戻り値はビット位置左端がMSB・右端がLSBの時のみ有効です。

---

## Core ファイル・クラス全体説明

Core 層（`lib/v_rtl_composer/core/` 配下。加えて `core/VHDL/`, `core/SystemC/` フロントエンドを含む）のソースファイルおよび内部クラスの概要です。

### `AlwaysBlock.rb` (`lib/v_rtl_composer/core/AlwaysBlock.rb`)

alwaysブロックに関するクラスを記述しているファイルです。

#### AlwaysBlock

alwaysブロック本体を表すクラスです。

#### SensitivityList

alwaysブロックのsensitivitylistを表すクラスです。

#### SensitivityVariable

sensitivity listの変数を表すクラスです。

### `BitRangeBase.rb` (`lib/v_rtl_composer/core/BitRangeBase.rb`)

ビット範囲や配列範囲の共通モジュールを記述しているファイルです。

#### BitRangeBase

ビット範囲や配列範囲のメソッドを記述しているモジュールです。ビット範囲や配列範囲のクラスでincludeしています。

#### Allow1bitRange

ビット範囲や配列範囲の記述で式が1個しかないケースを許容するフラグとして使っているモジュールです。変数の参照・代入のクラスでincludeしています。

### `Connectable.rb` (`lib/v_rtl_composer/core/Connectable.rb`)

#### Connectable

接続可能なクラスにincludeされるモジュールです。接続情報を生成するためのメソッドが記述されています。

ModulePort,VariableReference,LhsVariable,SensitivityVariable,WireExpressionでincludeされています。

### `Connection.rb` (`lib/v_rtl_composer/core/Connection.rb`)

#### Connection

接続情報のクラスです。VerilogModule.connectを実行したときに生成されます。ネット名、ビット幅・種類、接続先(Connectableをincludeしたクラス)のリスト、変数宣言の情報等を持ちます。接続チェック機能、階層リファクタリングの時にネットを分割・新規生成する機能(メソッド)も持っています。

### `ContinuousAssignment.rb` (`lib/v_rtl_composer/core/ContinuousAssignment.rb`)

#### ContinuousAssignment

assign文のクラスです。

### `ControlStatement.rb` (`lib/v_rtl_composer/core/ControlStatement.rb`)

制御文の共通モジュールを記述しているファイルです。各モジュールは、alwaysブロック内のクラス(ProceduralStatement.rb)およびgenerateブロック内のクラス(GenerateItems.rb)の両方で使われています。

#### IfStatement

if文の共通モジュールです。

#### ElseStatement

else文の共通モジュールです。

#### ForStatement

for文の共通モジュールです。

#### ForInitStatement

for文の初期値代入文の共通モジュールです。

#### ForCondExpression

for文の条件式の共通モジュールです。

#### ForUpdateStatement

for文の変数更新の共通モジュールです。

#### CaseStatement

case文の共通モジュールです。

#### CaseLabelBase

case文のラベルのベースモジュールです。

#### CaseLabelStatement

case文のラベル文の共通モジュールです。

#### CaseDefaultStatement

case文のdefaultラベルの共通モジュールです。

#### BeginBlock

begin-endブロックの共通モジュールです。

#### ReturnStatement

functionブロックのreturn文の共通モジュールです。未使用です。

### `EvalEnvironment.rb` (`lib/v_rtl_composer/core/EvalEnvironment.rb`)

#### EvalEnvironment

定数式を評価(eval)するための情報を保持しています。VerilogModule,GenerateBlock,InstanceがEvalEnvironmentオブジェクトを持ち、変数(reg,wire,integer,genvar,parameter,localparam)の定義を記録、検索します。Instanceの場合は、InstanceParameterの値も記録しています。また定数値(parameter)の一時的な変更も可能です。

### `Expression.rb` (`lib/v_rtl_composer/core/Expression.rb`)

式(右辺式)を表すクラスをまとめて記述しているファイルです。

#### Expression

式(右辺式)を表すクラスのベースクラスです。他のクラスは全てこのクラスを継承しています。名前に関するメソッドはエラーとなるように実装しています。

#### UnaryOp

単項演算のクラスです。

#### BinaryOp

二項演算のクラスです。

#### ConditionalOp

条件演算(三項演算)のクラスです。

#### Parenthesis

括弧のクラスです。

#### BitConcatenation

ビット連結のクラスです。

#### RepeatedBitConcatenationElement

ビット連結の中で使われる繰り返し記述のクラスです。

#### NumberConstant

数値定数のクラスです。

#### VariableBase

変数参照/関数呼び出しの共通のベースクラスです。名前に関するメソッドを実装しています。

#### VariableReference

変数参照のクラスです。

#### FunctionCall

関数呼び出しのクラスです。

#### BitSelector

変数参照(VariableReference)で使われるビット(範囲)選択のクラスです。

#### ElementSelector

変数参照(VariableReference)で使われる配列要素選択のクラスです。

### `FunctionBlock.rb` (`lib/v_rtl_composer/core/FunctionBlock.rb`)

#### FunctionBlock

関数宣言を表すクラスです。関数の戻り値は、関数名をキーとしてEvalEnvironmentに登録されます。

### `GenerateBlock.rb` (`lib/v_rtl_composer/core/GenerateBlock.rb`)

#### GenerateBlock

generateブロックを表すクラスです。

### `GenerateItems.rb` (`lib/v_rtl_composer/core/GenerateItems.rb`)

generateブロック内で使われる制御文等のクラスをまとめて記述しているファイルです。

#### GenerateItem

generateブロック内の制御文クラスの追加メソッドを記述しているモジュールです。

#### GenerateAssignment

genvarへの代入文のクラスです。

#### GenIfStatement

generateブロック内のif文のクラスです。

#### GenElseStatement

generateブロック内のelse文のクラスです。

#### GenForStatement

generateブロック内のfor文のクラスです。

#### GenForInitStatement

generateブロック内のfor文の初期化代入のクラスです。

#### GenForCondExpression

generateブロック内のfor文の条件判定のクラスです。

#### GenForUpdateStatement

generateブロック内のfor文の更新のクラスです。

#### GenCaseStatement

generateブロック内のcase文のクラスです。

#### GenCaseLabelStatement

generateブロック内のcase文ラベルのクラスです。

#### GenCaseDefaultStatement

generateブロック内のcase文defaultラベルのクラスです。

#### GenBeginBlock

generateブロック内のbegin～endブロックのクラスです。

### `Groupable.rb` (`lib/v_rtl_composer/core/Groupable.rb`)

#### Groupable

インスタンス等にグループ名設定等のメソッドを追加するモジュールです。グループ名は階層リファクタリングの時に変更対象かどうかの識別の為に使われます。

### `Instance.rb` (`lib/v_rtl_composer/core/Instance.rb`)

#### Instance

モジュールインスタンスを表すクラスです。

### `InstanceParameter.rb` (`lib/v_rtl_composer/core/InstanceParameter.rb`)

#### InstanceParameter

モジュールインスタンスのパラメーター引数を表すクラスです。

### `InstancePort.rb` (`lib/v_rtl_composer/core/InstancePort.rb`)

#### InstancePort

モジュールインスタンスの端子を表すクラスです。

### `LhsExpression.rb` (`lib/v_rtl_composer/core/LhsExpression.rb`)

左辺式(代入可能式)を表すクラスをまとめて記述しているファイルです。

#### LhsExpression

左辺式(代入可能式)を表すクラスの基底クラスです。ExpressionクラスからLhsExpressionクラスへの変換メソッドを提供しています。

#### LhsVariable

左辺の変数を表すクラスです。ビット範囲選択、配列要素選択の情報を持ちます。

#### LhsBitConcatenation

左辺のビット結合を表すクラスです。

#### LhsBitSelector

左辺の変数のビット範囲を表すクラスです。

#### LhsElementSelector

左辺の変数の配列位置を表すクラスです。

### `ParameterArgument.rb` (`lib/v_rtl_composer/core/ParameterArgument.rb`)

#### ParameterArgument

parameterの名前と値をEvalEnvironmentに登録するために使うクラスです。ParameterArgumentによる登録は一時的な値として扱われます。

### `ProceduralStatement.rb` (`lib/v_rtl_composer/core/ProceduralStatement.rb`)

alwaysブロックやfunctionブロック,taskブロック内部で使われる文のクラスをまとめて記述しているファイルです。

#### ProceduralStatement

各クラスの追加メソッドを統合するモジュールです。

#### ProceduralAssignment

代入文を表すクラスです。

#### ProcIfStatement

if文を表すクラスです。

#### ProcElseStatement

else文を表すクラスです。

#### ProcForStatement

for文を表すクラスです。

#### ProcForInitStatement

for文の初期化代入を表すクラスです。

#### ProcForCondStatement

for文の終了条件を表すクラスです。

#### ProcForUpdateStatement

for文の更新値代入を表すクラスです。

#### ProcCaseStatement

case文を表すクラスです。

#### ProcCaseLabelStatement

case文ラベルを表すクラスです。

#### ProcCaseDefaultStatement

case文のdefaultラベルを表すクラスです。

#### ProcBeginBlock

begin～endブロックを表すクラスです。

#### TaskCall

task呼び出しを表すクラスです。

#### EmptyStatement

空文を表すクラスです。

### `ProceduralVariableDeclaration.rb` (`lib/v_rtl_composer/core/ProceduralVariableDeclaration.rb`)

#### ProceduralVariableDeclaration

変数宣言に関するメソッドをまとめたモジュールです。VerilogModuleやGenerateBlockで使われています。

### `SyntaxRuleBase.rb` (`lib/v_rtl_composer/core/SyntaxRuleBase.rb`)

構文解析で文法規則を記述するために使うクラスをまとめて記述しているファイルです。

#### SyntaxRuleBase

各クラスで使う共通メソッド等を実装しているクラスです。以下のクラスは全てSyntaxRuleBaseの継承クラスです。説明中の「構文要素」とはSyntaxRuleBaseの継承クラスを意味しています。

#### Match

入力が引数と一致していることをチェックするクラスです。不一致は文法エラーとなります。一致した場合はアクションを実行し、次の入力を読み込みます。

#### Equal

入力が引数と一致していることをチェックするクラスです。不一致は文法エラーとなります。一致した場合はアクションを実行します。一致しても次の入力を先読みしないところがMatchとの相違点です。

#### Nop

構文解析には何も影響を与えません。引数にアクションがある場合は実行します。アクションのみを追加するために使用されることが多いです。また、チェック結果は常に一致しますので、Anyクラスの一番最後に記述するとcase文のdefaultのように機能します。

#### Sequence

連続した構文要素(SyntaxRuleBase継承クラス)が全て一致することを確認するクラスです。全て一致した場合はアクションを実行します。

#### Any

複数の構文要素(SyntaxRuleBase継承クラス)のうち、どれか一つが一致することを確認するクラスです。どれかが一致した場合はアクションを実行します。ひとつも一致しない場合は文法エラーとなります。

#### If

1番目の引数(構文要素)が一致したら、2番目以降の構文要素を解析し、全て満足していたらアクションを実行します。1番目の引数(構文要素)が一致しなかったら、後続の解析をスキップします。Ifクラス自体の一致結果は常にtrueとなりますので、else時に構文を変える必要がある場合はAnyクラスを使います。

#### While

1番目の引数(構文要素)が一致している間、2番目以降の構文要素を繰り替えして解析し、1番目の引数(構文要素)が一致しなくなったらループを終了し、アクションを実行します。繰り返しの構文で、前の方から順番に処理を行ないたいときに使用します。

#### RecursiveWhile

1番目と2番目の引数は、構文要素(SyntaxRuleBase継承クラス)、もしくは構文要素の配列です。1番目の引数(構文要素)が一致している間、自分自身を再帰的に呼びだします。一番最後にアクションを実行します。1番目の引数(構文要素)が一致しない場合、2番目の引数(構文要素)の一致確認をします。繰り返しの構文で、後ろの方から順番に処理を行ないたいときに使用します。

### `TaskBlock.rb` (`lib/v_rtl_composer/core/TaskBlock.rb`)

#### TaskBlock

task定義ブロックを表すクラスです。

### `VariableDeclaration.rb` (`lib/v_rtl_composer/core/VariableDeclaration.rb`)

変数宣言のクラスをまとめて記述しているファイルです。

#### VariableDeclaration

変数宣言の基底クラスです。

#### IntegerDeclaration

整数型変数宣言のクラスです。

#### GenvarDeclaration

genvar変数宣言のクラスです。

#### Reg

reg変数宣言のクラスです。

#### Wire

wire変数宣言のクラスです。

#### WireExpression

wire変数宣言に記述された式(assign文の右辺)のクラスです。

#### Parameter

parameter宣言のクラスです。

#### LocalParam

localparam宣言のクラスです。

#### BitRangeDefinition

変数宣言で使われるビット範囲定義のクラスです。

#### ArrayDefinition

変数宣言で使われる配列定義のクラスです。

### `VerilogBodyItems.rb` (`lib/v_rtl_composer/core/VerilogBodyItems.rb`)

#### VerilogBodyItems

VerilogModule本体に記述するメソッドを集めたモジュールです。GenerateBlockでもincludeしています。

### `VerilogException.rb` (`lib/v_rtl_composer/core/VerilogException.rb`)

本ライブラリで発生する例外クラスを集めたファイルです。

#### VerilogException

本ライブラリで発生する例外の基底クラスです。

#### VerilogOpenError

VerilogHDLファイルを読み込めなかったときに発生します。

#### VerilogEOFError

VerilogHDLファイルの末尾で発生します。コアクラス内部で処理しています。

#### VerilogSyntaxError

VerilogHDLファイル読み込み時に文法エラーで発生します。未対応の文法でも発生します。

#### VerilogNotImplemenationYet

未実装の機能の時に発生します。(未使用)

#### VerilogImplementaionError

コアAPI呼びだしで、VerilogHDL仕様に違反した使い方の場合などに発生します。

#### VerilogNotConstantExpression

定数式の計算の時に、定数式で無い場合に発生します。

#### VerilogDebugException

デバッグ時に発生します。(未使用)

#### VerilogCheckDesignError

接続チェックエラーの時に発生します。(未使用)

#### VerilogAbortException

return実行時に実行中断するために使います。(未使用)

### `VerilogFile.rb` (`lib/v_rtl_composer/core/VerilogFile.rb`)

#### VerilogFile

VerilogHDLファイル入出力のクラスです。

### `VerilogLex.rb` (`lib/v_rtl_composer/core/VerilogLex.rb`)

#### VerilogLex

VerilogHDLの字句解析のクラスです。字句解析の戻り値は、VerilogTokenクラスです。

### `VerilogLineReader.rb` (`lib/v_rtl_composer/core/VerilogLineReader.rb`)

#### VerilogLineReader

VerilogHDLの1行入力のクラスです。1行入力と同時にコメント削除、コンパイラディレクティブ処理を行ないます。

### `VerilogMacro.rb` (`lib/v_rtl_composer/core/VerilogMacro.rb`)

#### VerilogMacro

マクロ(`define)を扱うためのクラスです。

### `VerilogModule.rb` (`lib/v_rtl_composer/core/VerilogModule.rb`)

#### VerilogModule

VerilogHDLのmoduleのクラスです。rubyのModuleクラスと区別するため、VerilogModuleの名前にしています。

### `VerilogModuleInterface.rb` (`lib/v_rtl_composer/core/VerilogModuleInterface.rb`)

VerilogModuleにインターフェース(ModulePortとModuleParameter)クラスと関連クラスを記述しているファイルです。

#### VerilogModuleInterface

インターフェースの共通メソッドを記述した基底クラスです。

#### ModuleParameter

VerilogModuleのparameter引数のクラスです。

#### PortDeclaration

端子定義のクラスです。

#### ModulePort

端子定義のクラスです。

#### FunctionPort

functionの引数定義のクラスです。

#### TaskPort

taskの引数定義のクラスです。

#### FunctionReturnType

functionの戻り型のクラスです。

### `VerilogObject.rb` (`lib/v_rtl_composer/core/VerilogObject.rb`)

#### VerilogObject

全てのVerilog関連クラスの基底クラスです。コンストラクタ(new)やaddメソッド、removeメソッド、to_sメソッド関連等の各クラスの共通のメソッドを定義しています。

### `VerilogObjectArray.rb` (`lib/v_rtl_composer/core/VerilogObjectArray.rb`)

TopGeneratorクラスで使用する一括接続のための配列オブジェクトのクラスです。

#### VerilogObjectArray

一括接続のための各クラスの基底クラスです。

#### ModulePortArray

ModulePortの配列を表すクラスです。

#### InstancePortArray

InstancePortの配列を表すクラスです。

#### WireArray

Wireの配列を表すクラスです。

#### RegArray

Regの配列を表すクラスです。

#### ExpressionArray

Expressionの配列を表すクラスです。

#### InstanceArray

Instanceの配列を表すクラスです。

### `VerilogSyntaxRule.rb` (`lib/v_rtl_composer/core/VerilogSyntaxRule.rb`)

#### VerilogSyntaxRule

VerilogHDLの構文規則を定義しているクラスです。構文規則に従って、入力を解析します。

### `VerilogToken.rb` (`lib/v_rtl_composer/core/VerilogToken.rb`)

#### VerilogToken

VerilogHDLの字句解析の結果を表すクラスです。
