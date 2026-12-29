# Operations & Helper API リファレンス

[English](../../api-reference/operations.md) | **日本語**

* Copyright (c) 2017-2026 Junichiro Minamitani
* Supported by Verification Technology Inc.

[← ドキュメント目次へ戻る](../index.md) | [Core API リファレンス →](./core.md) | [CLI ガイド →](../vrtl-check.md)

## クイックナビゲーション

- [オペレーションクラス一覧](#オペレーションクラス一覧)
- [TopGeneratorクラス](#topgeneratorクラス)
- [ModuleGeneratorクラス](#modulegeneratorクラス)
- [HierarchicalInstanceクラス](#hierarchicalinstanceクラス)
- [HierarchicalOperationクラス](#hierarchicaloperationクラス)
- [ModuleRefactoringクラス](#modulerefactoringクラス)
- [HierarchicalThroughPortクラス](#hierarchicalthroughportクラス)
- [BufferInsertionクラス](#bufferinsertionクラス)
- [ExtractConnectInfoクラス](#extractconnectinfoクラス)
- [Obfuscationクラス](#obfuscationクラス)
- [ConnectionCheckerクラス](#connectioncheckerクラス)
- [FileListParserクラス](#filelistparserクラス)
- [ヘルパーメソッド](#ヘルパーメソッド)
- [Operations & Helpers ファイル全体説明](#operations--helpers-ファイル全体説明)

---

> **名前空間**: 本ドキュメントに記載されているすべてのクラス・モジュール・DSL ヘルパーメソッド（`VRtlComposer::DSL`）は `module VRtlComposer` 配下に定義されています。短縮名で記述する場合は `include VRtlComposer` を実行するか、`VRtlComposer::ModuleGenerator` / `VRtlComposer.BitRange(7, 0)` のように明示修飾して利用してください。

## オペレーションクラス一覧

### TopGenerator

Topモジュールのインテグレーション機能のクラスです。

### TopGeneratorConnectInfo

Topモジュールのインテグレーションの入力情報(接続情報)を記述するためのクラスです。ヘルパーメソッドでラップされており、クラスをそのまま使うことはありません。

### HierarchicalInstance

階層インスタンス名を表現するクラスです。

### HierarchicalOperation

階層処理の共通クラスです。

### ModuleGenerator

複数のTopモジュールを一括してインテグレーションするクラスです。

### ModuleRefactoring

階層リファクタリング機能のクラスです。複数のインスタンスを集めて一つのモジュールにまとめます。

### HierarchicalThroughPort

下位階層ネット引き出し機能のクラスです。下位階層にあるネットを一番上の階層まで端子を引き上げます。

### BufferInsertion

バッファ挿入機能のクラスです。モジュール端子の部分やモジュール・インスタンスの端子部分にバッファ(モジュール・インスタンス)を挿入する機能です。

### ExtractConnectInfo

モジュール内の接続情報をCSV形式でファイル出力する機能のクラスです。

### Obfuscation

トップモジュールを含み階層的に難読化を実行するクラスです。信号名、変数名、インスタンス名、下位階層のモジュール名、ポート名、parameter名を変更します。トップモジュールのポート名、parameter名は変更しません。

## TopGeneratorクラス

Topモジュールのインテグレーション機能のクラスです。

> **補足**: 通常の複数モジュール生成やトップ統合ワークフローでは、内部で `TopGenerator` を呼び出しつつ、リンク・同名ポート自動接続・空きポート自動引き出し・ファイル出力・接続チェックを一括実行する [`ModuleGenerator`](#modulegeneratorクラス) の利用を推奨します。手動での `link` 制御、`OutputMux` / `InputDemux` の生成、細かな空きポート処理など低レベル制御を行いたい場合に `TopGenerator` を直接使用してください。

### 基本的な使い方

```ruby
require "v_rtl_composer"
include VRtlComposer

# 1. 入力検索ディレクトリと出力先ディレクトリを設定
RtlFile.set_read_directory_path(["./rtl"])
RtlFile.set_write_directory("./output")

# 2. 既存 RTL モジュールを読み込み（フル読込 または ポートのみ読込）
RtlFile.read("FIFO.v")
RtlFile.read("REG.v", :port_only)

# 3. ポート宣言・インスタンス配置・リンク（ビット幅確定）・接続を実行
topgen = TopGenerator.new("ABTOP")
topgen.generate([ModulePort, [[:input, "clk"], [:input, "reset"]]])
topgen.generate([Instance, "FIFO", "u_fifo"])
topgen.link
topgen.generate([Connection, start_ModulePort(["clk", "reset"]), generate_Net, find_InstancePort("u_fifo")])

# 4. 未定義サブモジュール生成・RTL ファイル出力・接続チェック
topgen.generate_module
topgen.write_generated_module
topgen.check_design
```

`OutputMux` / `InputDemux` 生成やインライン HDL マージを含むより詳細な参考例は、`samples/05_other_samples/legacy/top_module_generation.rb` を参照してください。

### スタティック・メソッド

#### new(modName)

引数は生成するTopモジュール名で、文字列またはVerilogModuleオブジェクトです。

### インスタンス・メソッド

#### generate(commandLine)

commandLine引数(Array)により、Topモジュールのインテグレーションを行なう。

引数の形式は次のいずれかになります。

1.  [ModulePort,端子仕様配列,名前変更ブロック]

2.  [ModulePortArray,端子仕様配列,名前変更ブロック]

3.  [Parameter,名前,値]

4.  [Instance,module名,instance名]

5.  [InstanceParameter,instance名,parameter名,値]

6.  [InstancePort,instance名,端子仕様配列,名前変更ブロック]

7.  [InstancePortArray,instance名,端子仕様配列,名前変更ブロック]

8.  [Connection,始点,net名,終点]

9.  [Connection,始点,net名]

10. [Connection,net名,終点]

11. [OutputMux,出力信号名,選択信号リスト,入力信号リスト]

12. [Multiplexer,出力信号名,選択信号リスト,入力信号リスト]

13. [InputDeux,入力信号名,選択信号リスト,出力信号リスト,
    非選択時出力値]

##### モジュール端子の生成

###### 書式

```ruby
[ModulePort, 端子仕様配列, 名前変更ブロック]
[ModulePortArray, 端子仕様配列, 名前変更ブロック]
```

###### 説明

モジュールの端子を生成します。ModulePort または
ModulePortArrayのどちらも同じです。

###### 引数

**端子仕様配列**

端子仕様を任意の個数並べた配列です。1個の端子仕様が1個の端子を表します。

```ruby
端子仕様配列 = [端子仕様, 端子仕様, ...]
```

**端子仕様**

端子の名前、ビット幅、入出力方向を配列形式で定義します。

```ruby
端子仕様 = [方向, 端子名, ビット幅]
```

各要素の型は次のとおりです。ビット幅定義が存在しない場合は1ビット幅となります。配列の要素は順不同です。

- 方向=シンボル(:input :output :inoutのいずれかの値)

- 端子名=文字列

- ビット幅=なし　or　BitRange(数字,数字)

**名前変更ブロック**

端子名を変更するためのブロック(Rubyスクリプトで{}で囲まれた記述)です。ブロックの戻り値は、端子名を表す文字列です。名前変更ブロックが無ければ、名前は変更しません。

名前変更ブロックが存在する場合、端子仕様配列の全ての要素(端子)に対して、名前変更ブロックを適用します。

```ruby
名前変更ブロック = なし or change_name { ブロック記述 }
```

ブロック記述の例：

```ruby
change_name { |port| "#{port.name}_ch0" }
```

この記述は、端子名の末尾に"_ch0"を追加する例です。

ブロックの引数はModulePortオブジェクトで、名前はnameメソッドで取得可能、入出力方向はdirectionメソッドで取得可能です。directionメソッドの戻り値は、:input,
:output, :inoutのいずれかです。

次の例は、入出力方向により名前を変更する場合の記述例です。

```ruby
change_name { |port|
  if port.direction == :input then
    "#{port.name}_i"
  else
    "#{port.name}_o"
  end
}
```

change_name{}の戻り値はオブジェクト(Procクラス)ですので、複数個所で同じ記述を使う場合は、事前に変数に代入しておけば、複数個所で記述(参照)することができます。

##### モジュールパラメータの生成

###### 書式

```ruby
[Parameter, 名前, 値]
```

###### 説明

**モジュールのparameterを生成します。**

###### 引数

- **名前 = 文字列**

- **値 = 整数値 or Verilog数値表記の文字列 (ex "4'b0101")**

##### インスタンスの生成

###### 書式

```ruby
[Instance, module名, instance名]
```

###### 説明

モジュール・インスタンスを生成します。

モジュール定義が既に読み込まれている場合、端子定義を参照し、インスタンスの端子も自動生成します。モジュール定義が存在しない場合、モジュールを新規生成することができます。モジュール定義を新規生成する場合は、インスタンス生成後(端子生成後)に、generate_module()メソッドを使います。

###### 引数

**module名**

モジュール名を文字列で指定します。

**instance名**

インスタンス名を文字列で指定します。

##### インスタンスのパラメータ引数の生成

###### 書式

```ruby
[InstanceParameter, instance名, parameter名, 値]
```

###### 説明

インスタンスに渡すparameter引数(parameter再定義)を生成します。

###### 引数

- instance名 = 文字列

- parameter名 = 文字列

- 値 = 整数値 or Verilog数値表記の文字列(ex "4'b0101")

##### インスタンスの端子の生成

###### 書式

```ruby
[InstancePort, instance名, 端子仕様配列, 名前変更ブロック]
[InstancePortArray, instance名, 端子仕様配列, 名前変更ブロック]
```

###### 説明

インスタンスの端子を生成します。InstancePortもしくはInstancePortArrayのどちらも同じです。

###### 引数

**Instance名**

対象となるインスタンス名を文字列で指定します。

**端子仕様配列**

端子仕様を任意個並べた配列です。1個の端子仕様が1個の端子を表します。

```ruby
端子仕様配列 = [端子仕様, 端子仕様, ...]
```

**端子仕様**

端子の名前、入出力方向、ビット幅を配列形式で記述します。ビット幅が存在しない場合は1ビット幅になります。

```ruby
端子仕様 = [方向, 端子名, ビット幅]
```

各要素の型は次のとおりです。配列の要素は順不同です。

- 方向 = シンボル (値は、:input :output :inoutのいずれかです)

- 端子名 = 文字列

- ビット幅 = なし または、BitRange(数字,数字)

**名前変更ブロック**

端子名を変更するためのブロック(Rubyスクリプトで{}で囲まれた記述)です。ブロックの戻り値は、端子名を表す文字列です。名前変更ブロックが無ければ、名前は変更しません。

```ruby
名前変更ブロック = なし or change_name { ブロック記述 }
```

ModulePortの名前変更ブロックと同様です。

##### 端子間の接続の生成

###### 書式

```ruby
[Connection, 始点, ネット名, 終点]
[Connection, 始点, ネット名]
[Connection, ネット名, 終点]
```

###### 説明

始点と終点を接続します。始点, ネット名, 終点の引数は順不同です。

**接続機能の基本的な動作**

正規表現や文字列の配列などで始点の端子(ModulePortまたはInstancePort)を検索し、それと同じ名前のネットを生成し、さらにネットと同じ名前の終点の端子(ModulePortまたはInstancePort)を検索して接続します。

ネットや終点は検索と生成のどちらでも対応可能です。

デフォルトではネットや終点を検索・生成する時は同じ名前を使いますが、名前変更ブロックで変更することができます。

インスタンスの端子に設定する式はデフォルトではネット名になりますが、別の記述に変更することができます。

**始点**

始点は次のいずれかです。

**start_ModulePort(port検索パターン)**

始点のModulePortを指定します。

**start_InstancePort(instance名, port検索パターン, 式変更ブロック)**

始点のInstancePortを指定します。instance名は1つのインスタンスのみを指定可能です。

式変更ブロックは、端子に設定(接続)する式を定義します。この引数が存在しない場合、ネット名がそのまま設定されます。

始点が存在しない場合は、ネット名でstart_Netを指定する必要があります。

**ネット名**

ネット名は次のいずれかになります。なお、始点と終点のいずれかがModulePortの場合、ネット名はModulePort名と同一である必要があります。

**generate_Net(名前変更ブロック)**

接続するネット名を指定します。指定したネットを自動生成します。名前変更ブロックが存在しない場合は、始点の端子名と同一名称になります。

**find_Net(名前変更ブロック)**

接続するネット名を指定します。指定したネットは既に存在していなければなりません。名前変更ブロックが存在しない場合は、始点の端子名と同一名称になります。

**start_Net(net検索パターン)**

始点が存在しない場合に使用します。この形式ではネット名は既に存在していなければなりません。

**set_Constant(値)**

始点に定数値を設定します。値は整数値、または
Verilog数値表記の文字列(ex "4'b0101")です。

**leave_open**

始点に何も接続しないことを指定します。これを指定すると空き端子の一括接続の対象外となり、また、接続チェックでも空き端子エラーを表示しません。逆にこの端子にネットが接続されていると、接続チェックでエラーを表示します。始点のinstanceは複数指定可能です。

**set_all_bit(値)**

始点の全ビットに0 or
1を設定します。空き端子の全ビットに固定値を設定する用途を想定しています。接続対象の端子の幅に応じて適切なビット幅指定を付加します。始点のinstanceは複数指定可能です。fix_open_input_instance_port()メソッドと同一機能です。

**終点**

終点は次のいずれかになります。

**find_InstancePort(instance名, 名前変更ブロック, 式変更ブロック)**

終点のInstancePortを指定します。InstancePortは既に存在している必要があります。

instance名で対象のインスタンスを指定します。複数個のインスタンスを指定可能ですが、各インスタンスに存在する終点の個数と始点の個数は同一である必要があります。

名前変更ブロックで接続先の端子名を指定します。名前変更ブロックが存在しない場合、ネット名と同一名称の端子が検索されます。

式変更ブロックは、端子に設定する式を定義します。この引数が存在しない場合、ネット名が設定されます。

**generate_InstancePort(instance名, 名前変更ブロック, オプション, 式変更ブロック)**

**generate_InstancePort(instance名, オプション, 名前変更ブロック, 式変更ブロック)**

終点のInstancePortを指定します。InstancePortを自動生成します。

オプションに :opposite_direction
が設定されていると、始点の入出力方向と逆方向のInstancePortを生成します。

instance名で対象のインスタンスを指定します。複数個のインスタンスを指定可能ですが、各インスタンスに存在する終点の個数と始点の個数は同一である必要があります。

名前変更ブロックで接続先の端子名を指定します。名前変更ブロックが存在しない場合、ネット名と同一名称の端子が生成されます。

式変更ブロックは、端子に設定する式を定義します。この引数が存在しない場合、ネット名が設定されます。

**find_ModulePort(名前変更ブロック)**

終点のModulePortを指定します。ModulePortは既に存在している必要があります。

**generate_ModulePort(名前変更ブロック)**

終点のModulePortを指定します。ModulePortを自動生成します。生成するModulePortの方向とビット幅は始点(のInstancePort)と同じになります。

**始点・終点・ネット名指定の引数**

**instance名**

検索対象となるインスタンスを次のいずれかで指定します。始点では対称となるインスタンスは1個のみです。

- 文字列

- 正規表現

- 配列(要素は文字列or正規表現)

**port検索パターン**

端子名を次のいずれかで指定します。

- 文字列

- 正規表現

- 配列(要素は文字列or正規表現)

**net検索パターン**

ネット名を次のいずれかで指定します。

- 文字列

- 正規表現

- 配列(要素は文字列or正規表現)

**名前変更ブロック**

ネット名や端子名を変更するためのブロック(Rubyスクリプトで{}で囲まれた記述)です。

```ruby
change_name { ブロック }
```

ブロックの戻り値は、ネット名や端子名を表す文字列です。名前変更ブロックを省略した場合、名前は変更しません。

**ブロック記述の例**

```ruby
change_name { |port| "#{port.name}_ch0" }
```

この記述は端子名の末尾に"_ch0"を追加する例です。

ネット名生成のブロック引数はInstancePortオブジェクトで、端子名生成のブロック引数はWireオブジェクトになります。いずれもnameメソッドでオブジェクトの名前を取得できます。引数がInstancePortの場合、directionメソッドで入出力方向を取得可能です。directionメソッドの戻り値は、:input,:output,:inoutのいずれかです。

次は入出力で名前を変更する場合の例です。

```ruby
change_name { |port|
  if port.direction == :input then
    "#{port.name}_i"
  else
    "#{port.name}_o"
  end
}
```

**式変更ブロック**

InstancePortに接続する式を変更するためのブロック(Rubyスクリプトで{}で囲まれた記述)です。

```ruby
change_expression { ブロック }
```

ブロックの戻り値は、Verilogの式を表す文字列です。式変更ブロックが無ければ、ネット名がそのまま接続されます。

**ブロック引数が1個の場合**

引数はWireオブジェクトになります。

```ruby
change_expression { |net| "#{net.name}[5:3]" }
```

この記述はネット名の末尾に"[5:3]"を追加する例です。

**ブロック引数が2個の場合**

引数はWireオブジェクト、Instanceオブジェクトの順番になります。

```ruby
change_expression { |net, instance|
  m = instance.name.match(/(\d+)$/) && "#{net.name}[#{m[1]}]"
}
```

この記述はインスタンス名の末尾の数字と対応するネットのビットと接続する「ビットばらし接続」の例です。

**ブロック引数が3個の場合**

引数はWireオブジェクト、Instanceオブジェクト、InstancePortオブジェクトの順番になります。

**ビット範囲指定**

InstancePortへのネット接続でビット範囲のみを指定する場合に使用します。

```ruby
BitSelect(left, right=nil)
```

戻り値は、ビット範囲を指定する式変更ブロックです。式変更ブロック(change_expression)でビット範囲のみを指定する場合に相当し、式変更ブロック(change_expression)と同時に使用することはできません。

**引数が1個の場合**

引数はネット名の1bit指定になります。

```ruby
find_InstancePort("inst", "addr", BitSelect(11))
```

この記述はネット名の末尾に"[11]"を追加する例で、addr[11]となります。

**引数が2個の場合**

引数はビット範囲(左端、右端)の指定になります。

```ruby
find_InstancePort("inst", "addr", BitSelect(11, 0))
```

この記述はネット名の末尾に"[11:0]"を追加する例で、addr[11:0]となります。

##### 出力マルチプレクサの生成

###### 書式

```ruby
[OutputMux, 出力信号名, 選択信号リスト, 入力信号リスト]
[Multiplexer, 出力信号名, 選択信号リスト, 入力信号リスト]
```

###### 説明

複数の入力信号を選択して1本の信号を出力するマルチプレクサ記述をassign文として生成します。テスト回路の生成等の用途を想定しています。generate_multiplexer()メソッドと同等の機能ですが、引数の指定方法が異なります。

生成例：

```verilog
assign 出力信号 = 選択信号1 ? 入力信号1 :
                 選択信号2 ? 入力信号2 :
                 選択信号3 ? 入力信号3 : ... : 入力信号n;
```

ここで使用する信号は全て事前に生成(宣言)されている必要があります。

###### 引数

**出力信号名**

出力信号名(assign文の左辺)を文字列で指定します。

**選択信号リスト**

選択信号を次のようなRubyの配列の形式で記述します。

```ruby
[選択信号1, 選択信号2, 選択信号3, ..., 選択信号n]
```

- 選択信号は文字列です。信号名だけでなく、Verilogの式を記述することができます。

- 全ての選択信号は1ビット幅でなければいけません。また、one
  hot論理でなければいけません。

- 入力信号リストの個数と同一でなければいけません。

**入力信号リスト**

入力信号を次のようなRubyの配列の形式で記述します。

```ruby
[入力信号1, 入力信号2, 入力信号3, ..., 入力信号n]
```

- 入力信号は文字列です。信号名だけでなく、Verilogの式を記述することができます。

- 全ての入力信号は同一のビット幅でなければいけません。

- 選択信号リストの個数と同一でなければいけません。

##### 入力信号デマルチプレクサの生成

###### 書式

```ruby
[InputDemux, 入力信号名, 選択信号リスト, 出力信号リスト, 非選択時出力レベル]
```

###### 説明

入力信号を複数の出力先に切り替えるデマルチプレクサ記述をassign文として生成します。テスト回路の生成等の用途を想定しています。generate_demultiplexer()メソッドと同等の機能ですが、引数の指定方法が異なります。

生成例：

```verilog
assign 出力信号1 = 選択信号1 & 入力信号;
assign 出力信号2 = 選択信号2 & 入力信号;
...
assign 出力信号n = 選択信号n & 入力信号;
```

また、非選択時の出力レベルを1に指定すると、次の記述が生成されます。

```verilog
assign 出力信号 = ~選択信号 | 入力信号;
```

ここで使用する信号は全て事前に生成(宣言)されている必要があります。

###### 引数

**入力信号名**

入力信号名を文字列で指定します。変数名だけではなく、Verilogの式を記述できます。

**選択信号リスト**

選択信号を次のようなRubyの配列の形式で記述します。

```ruby
[選択信号1, 選択信号2, 選択信号3, ..., 選択信号n]
```

- 選択信号は文字列です。信号名だけでなく、Verilogの式を記述することができます。

- 全ての選択信号は1ビット幅でなければいけません。また、one
  hot論理でなければいけません。

- 出力信号リストの個数と同一でなければいけません。

**出力信号リスト**

出力信号を次のようなRubyの配列の形式で記述します。

```ruby
[出力信号1, 出力信号2, 出力信号3, ..., 出力信号n]
```

または、次のように非選択時の出力レベルを組にして指定こともできます。

```ruby
[
  [出力信号1, 非選択時出力レベル1],
  [出力信号2, 非選択時出力レベル2],
  ...,
  [出力信号n, 非選択時出力レベルn]
]
```

- 出力信号は文字列です。信号名だけでなく、Verilogの式(assign文の左辺式)を記述することができます。

- 全ての出力信号は同一のビット幅でなければいけません。

- 選択信号リストの個数と同一でなければいけません。

- 非選択時出力レベルは、0 or 1
  の整数値で表現します。0の時はAND記述、1の時はOR記述が生成されます。

- 出力信号だけの記述と、非選択時の出力レベルを組にした記述は、混在して記述できます。

**非選択時出力レベル**

非選択時出力レベルを次のようなRubyの配列の形式で記述します。

省略した場合は全ての配列要素が0とみなされます。[**出力信号リスト**](#出力信号リスト)での非選択時出力レベル指定と重複する場合は、ここでの指定は無視されます。

```ruby
[非選択時出力レベル1, 非選択時出力レベル2, ..., 非選択時出力レベルn]
```

- 非選択時出力レベルは、0 or 1
  の整数値で表現します。0の時はAND記述、1の時はOR記述が生成されます。

- 出力信号リストの個数と同一でなければいけません。

#### connect_same_name_instance_ports(port検索パタン, net名変更ブロック)

インスタンスの空き端子(未接続の端子)のうち、同一の端子名同士を自動的に接続します。端子名と同一のmodule端子定義とwire定義が存在しなければ、wire宣言を自動的に追加します。leave_open
を設定された端子は対象外になります。

##### 引数

###### port検索パタン

接続対象の端子を指定します。これを省略すると全ての空き端子が対象になります。

- 文字列

- 正規表現

- 配列 (要素は 文字列 or 正規表現)

###### net名変更ブロック

インスタンス端子に接続するwireの名前を生成するブロック(Rubyスクリプトで{}で囲まれた記述)を指定します。これを省略すると端子名と同一のwireが生成されます。

```ruby
change_name { ブロック }
```

ブロックの戻り値は、ネット名を表す文字列です。

**ブロック記述の例**

```ruby
change_name { |netName| "#{netName}_ch0" }
```

この記述はネット名の末尾に"_ch0"を追加する例です。generateメソッドの引数に使用される場合と異なり、ここで使う場合は、ブロックの引数は文字列となります。

#### connect_open_instance_ports_to_module_ports(port検索パタン, net名変更ブロック)

インスタンスの空き端子(未接続の端子)を、モジュールの端子に接続します。端子名と同一のmodule端子が存在するとそれに接続し、存在しなければmodule端子を自動的に追加します。leave_open
を設定された端子は対象外になります。

##### 引数

###### port検索パタン

接続対象の端子を指定します。これを省略すると全ての空き端子が対象になります。

- 文字列

- 正規表現

- 配列 (要素は 文字列 or 正規表現)

###### net名変更ブロック

インスタンス端子に接続するモジュール端子の名前を生成するブロック(Rubyスクリプトで{}で囲まれた記述)を指定します。これを省略すると端子名と同一のモジュール端子が生成されます。

```ruby
change_name { ブロック }
```

ブロックの戻り値は、ネット名を表す文字列です。

**ブロック記述の例**

```ruby
change_name { |netName| "#{netName}_ch0" }
```

この記述はネット名の末尾に"_ch0"を追加する例です。generateメソッドの引数に使用される場合と異なり、ここで使う場合は、ブロックの引数は文字列となります。

#### fix_open_input_instance_port(instance名,port検索パターン,固定値)

インスタンスの入力端子のうち、何も接続されていない端子に固定値を設定します。

##### 引数

###### instance名

instance名を指定します。次のうちいずれかになります。

- 文字列

- 正規表現

- 配列 (要素は 文字列 or 正規表現)

###### port検索パターン

対象となる端子を指定します。これを省略すると全ての端子が対象になります。次のうちいずれかになります。

- 文字列

- 正規表現

- 配列 (要素は 文字列 or 正規表現)

###### 固定値

設定する固定値を整数で指定します。これを省略すると0になります。

- all0を指定します。

- all1を指定します。

- その他10進数値として設定します。

#### generate_multiplexer(出力信号名, 入力信号リスト, オプション)

複数の入力信号を選択して1本の信号を出力するマルチプレクサ記述をassign文として生成します。

生成例：

```verilog
assign 出力信号 = 選択信号1 ? 入力信号1 :
                 選択信号2 ? 入力信号2 :
                 選択信号3 ? 入力信号3 : ... : 入力信号n;
```

ここで使用する信号は全て事前に生成(宣言)されている必要があります。

##### 引数

###### 出力信号名

出力信号名(assign文の左辺)を文字列で指定します。

###### 入力信号リスト

入力信号と選択信号の組み合わせを次のようなRubyの配列の形式で記述します。

```ruby
[
  [選択信号1, 入力信号1],
  [選択信号2, 入力信号2],
  [選択信号3, 入力信号3],
  ...
  [選択信号n, 入力信号n]
]
```

- 選択信号、入力信号とも文字列です。

- 選択信号、入力信号とも信号名だけでなく、Verilogの式を記述することができます。

- 全ての入力信号のビット幅は同一でなければいけません。

- 全ての選択信号は1ビット幅でなければいけません。また、one
  hot論理でなければいけません。

###### オプション

三項演算子(条件演算子)、AND-OR、単純ORのどの形式で生成するかを指定します。省略すると三項演算子(条件演算子)となります。指定できる値は次のいずれかです。

- :cond_op

- :and_or

- :or

OR形式の時、選択信号1～nは使用されませんので、選択信号はnilでも構いません。

条件演算子の場合、一番最後の条件(選択信号n)は使用されませんのでnilでも構いません。

#### generate_demultiplexer(入力信号名, 出力信号リスト)

入力信号を複数の出力先に切り替えるデマルチプレクサ記述をassign文として生成します。

生成例：

```verilog
assign 出力信号1 = 選択信号1 & 入力信号;
assign 出力信号2 = 選択信号2 & 入力信号;
...
assign 出力信号n = 選択信号n & 入力信号;
```

また、非選択時の出力レベルを1に指定すると、次の記述が生成されます。

```verilog
assign 出力信号 = ~選択信号 | 入力信号;
```

ここで使用する信号は全て事前に生成(宣言)されている必要があります。

##### 引数

###### 入力信号名

入力信号名を文字列で指定します。

###### 出力信号リスト

出力信号と選択信号の組み合わせを次のようなRubyの配列の形式で記述します。

```ruby
[
  [選択信号1, 出力信号1, 非選択時出力レベル],
  [選択信号2, 出力信号2, 非選択時出力レベル],
  [選択信号3, 出力信号3, 非選択時出力レベル],
  ...
  [選択信号n, 出力信号n, 非選択時出力レベル]
]
```

- 選択信号、出力信号とも文字列です。

- 選択信号、出力信号とも信号名だけでなく、Verilogの式を記述することができます。

- 全ての出力信号のビット幅は同一でなければいけません。

- 全ての選択信号は1ビット幅でなければいけません。また、one
  hot論理でなければいけません。

- 非選択時出力レベルは、0 or 1
  の整数値で表現します。0の場合は省略可能です。

#### topModule

生成しているtopモジュールのオブジェクト(VerilogModuleクラス)を返します。

#### generate_module

generate([Instance,,,,])で生成したインスタンスのうち、既存のモジュール定義が無い場合、対応するモジュールを自動生成します。生成したモジュールは端子定義のみの記述となります。

#### link

InstancePortのビット幅定義を確定します。具体的には対応するモジュール定義を検索し、対応する端子のビット幅や入出力方向の情報をInstancePortにコピーします。同時にモジュール側の端子定義でビット幅にparameterが使われている場合、定数値への変換を行います。

#### check_design

接続チェックを行ないます。

#### write_generated_module

topモジュールおよびgenerate_module()で生成したモジュールのVerilog
HDL記述をファイル出力します。

## ModuleGeneratorクラス

複数の階層(モジュール)を一括してインテグレーションするクラスです。内部でTopGeneratorクラスを使用しています。

### スタティック・メソッド

#### new

ModuleGeneratorオブジェクトを生成します。

### インスタンス・メソッド

#### generate(commandLine)

commandLine引数(Array)により、モジュール生成を行います。引数の形式は次のいずれかになります。

1.  [正規表現,
    TopGeneratorコマンド…]

2.  [モジュール名,
    TopGeneratorコマンド…]

次の順番で各モジュールの生成を行います。

1.  グローバルな生成コマンド(引数形式 1)のうち、モジュール名が正規表現にマッチしたものを実行

2.  モジュール個別の生成コマンド(引数形式 2)を実行

3.  同じ名前の空き端子同士を接続([`connect_same_name_instance_ports`](#connect_same_name_instance_portsport検索パタン-net名変更ブロック))

4.  空き端子をモジュール端子に接続([`connect_open_instance_ports_to_module_ports`](#connect_open_instance_ports_to_module_portsport検索パタン-net名変更ブロック))

5.  サブモジュールの自動生成([`generate_module`](#generate_module))

6.  生成モジュールのファイル出力([`write_generated_module`](#write_generated_module))

7.  接続チェック([`check_design`](#check_design))

なお、Connectionコマンド([端子間の接続の生成](#端子間の接続の生成))の実行前に自動的にlinkコマンド([`link`](#link))を実行します。

##### グローバルな生成コマンドの指定

###### 書式

```ruby
[正規表現, TopGeneratorコマンド, ...]
```

###### 説明

正規表現にマッチするモジュール名の生成時に、引数のTopGeneratorコマンドを適用します。複数個を指定可能で、モジュール生成時にマッチした全てのコマンドを適用します。

###### 引数

**正規表現**

後続のTopGeneratorコマンドを適用するモジュール名にマッチする条件を指定します。

**TopGeneratorコマンド**

モジュールの生成コマンド([`generate(commandLine)`](#generatecommandline) の引数)を記述します。複数個を記述可能です。

##### モジュールの生成コマンドの指定

###### 書式

```ruby
[モジュール名, TopGeneratorコマンド, ...]
```

###### 説明

モジュールを生成します。

###### 引数

**モジュール名**

生成するモジュールの名前を文字列で指定します。

**TopGeneratorコマンド**

モジュールの生成コマンド([`generate(commandLine)`](#generatecommandline) の引数)を記述します。複数個を記述可能です。

#### set_skip_already_connected_ports

既に接続されている端子をconnection指定してもエラーを出さず(無視して)次の処理へ進めます。generate()の実行前に呼び出します。

#### set_skip_auto_instance_port_connection

同一名称の空き端子同士の自動接続をスキップします。generate()の実行前に呼び出します。

#### set_skip_auto_module_port_generation

空き端子の自動的なmodule端子への接続をスキップします。generate()の実行前に呼び出します。

#### setPrintBackTrace

ライブラリのデバッグ用。通常は使用しない。

## HierarchicalInstanceクラス

階層インスタンス名を表現するクラスです。

### スタティック・メソッド

#### new(hierInstString)

階層インスタンス名の文字列を引数にして、HierarchicalInstanceオブジェクトを生成します。

#### setSeparator(sep)

階層の区切り文字を設定します。初期値は"/"です。

### インスタンス・メソッド

#### length

階層の数を返します

#### first

階層の一番最初のインスタンス名を返します。

#### rest

下の階層のインスタンス(HiearchicalInstanceオブジェクト)を返します。

#### parent

一つ上の階層のインスタンス(HiearchicalInstanceオブジェクト)を返します。

#### shift

階層を一つ下に下がります。

#### targetInstance?

一番下の階層まで降りて、目的とするインスタンスであることを示します。

#### empty?

階層が無いことを示します。

#### each(&block)

各階層のインスタンス名を引数にしてブロックを実行します。

#### to_s

文字列形式に変換します。

## HierarchicalOperationクラス

階層処理の共通クラスです。階層処理が必要なオペレーションクラスは、このクラスを継承して記述します。

### スタティック・メソッド

#### new(モジュール名)

階層処理を行なう最上位階層module名を引数にします。

### インスタンス・メソッド

#### build_hierarchically(モジュール名)

階層的にbuild処理を行ないます。引数を省略すると最上位階層から実行します。

#### uniquify_hierarchically(モジュール名,階層インスタンス名)

階層的にuniquify処理を行ないます。階層インスタンス名(HierarchicalInstance)で指定する階層パスに複数回参照されている(インスタンスされている)モジュールが存在すると、別名でコピーします。

#### expand_hierarchically(モジュール名,階層インスタンス名)

階層的にgenerateブロックの展開処理を行ないます。階層インスタンス名(HierarchicalInstance)が指定する階層パスにgenerateブロックが存在すると、展開します。

#### connect_hierarchically(モジュール名)

階層的に接続情報を生成します。引数を省略すると最上位階層から実行します。

#### check_hierarchically(モジュール名)

階層的に接続チェックを行ないます。接続情報の生成とチェックを連続して実行します。引数を省略すると最上位階層から実行します。

#### check_design

階層的に接続チェックを行ないます。実際の処理内容は、build_hierarchically(),check_hierarchically()を順番に呼びだします。

#### set_all_instance_check(value)

trueに設定すると階層的な接続チェックで全てのインスタンスを対象にします。1つのモジュールが複数回インスタンスされている場合は、同一のモジュールを複数回接続チェックを行います。1つのモジュールがparameter引数(InstanceParameter)を変更して複数個インスタンスされている場合に使用します。デフォルトではfalseで、1つのモジュールにつき1回のみ接続チェックを行います。

#### write_update_module

変更されたモジュールのみをファイル出力します。

## ModuleRefactoringクラス

階層リファクタリング機能のクラスです。複数のインスタンスを集めて一つのモジュールにまとめます。電源ドメインに対応したモジュールの自動生成等の用途を想定しています。HierarchicalOperationクラスを継承しています。

### スタティック・メソッド

#### new(モジュール名)

階層リファクタリング機能を実行するトップモジュール名を指定します。

### インスタンス・メソッド

#### refactor(移動対象インスタンス名リスト,グループ名)

##### 移動対象インスタンス名リスト

次のいずれかの要素の配列で、移動対象のインスタンス名を指定します。

- 文字列

- HierarchicalInstance

文字列の場合は、HierarchicalInstanceに変換されますので、階層区切り文字は
HiearchicalInstanceの設定と同一である必要があります。

##### グループ名

リファクタリング対象のグループ名を文字列で指定します。

リファクタリング後に生成される新しいモジュール名は、「トップモジュール名_グループ名」となります。

## HierarchicalThroughPortクラス

下位階層ネット引き出し機能のクラスです。下位階層にあるネットを一番上の階層まで端子を引き上げます。HierarchicalOperationクラスを継承しています

### スタティック・メソッド

#### new(モジュール名)

下位階層ネットを引き出してくるモジュール名を指定します。この階層まで引き出します。

### インスタンス・メソッド

#### set_port_name_generator{ブロック}

ネットを引き出す時のポート名の生成方法を指定します。デフォルトでは、"ネット名_port"となります。

ブロックの例：

```ruby
set_port_name_generator { |net| "#{net.name}_debug" }
```

ブロックの引数はWireオブジェクトになり、nameメソッドで名前を取得します。なお、ポート名を変更できるのは、出力ポート生成の時のみです。

#### set_port_direction(方向)

生成するポートの方向を設定します。設定値は:inputまたは:outputです。デフォルトは:outputです。

#### generate_through_port(階層インスタンス,net検索パターン)

##### 引数

###### 階層インスタンス

引き出す対象になる階層インスタンスを指定します。型は文字列またはHierarchicalInstanceクラスです。

###### net検索パターン

文字列or正規表現or配列(要素は文字列or正規表現)で引き出すネット名を指定します。

## BufferInsertionクラス

バッファ挿入機能のクラスです。モジュール端子の部分やインスタンスの端子部分にバッファを挿入する機能です。バッファだけでなく、任意のモジュールを挿入可能です。挿入モジュールには、信号線のビット幅を可変にするためのparameterが必須です。

### スタティック・メソッド

#### new(モジュール名)

バッファ挿入するモジュール名を指定します。

### インスタンス・メソッド

#### set_buffer_cell(モジュール名)

挿入するバッファのモジュール名を指定します。

#### set_buffer_cell_port_name(入力端子名, 出力端子名)

バッファの入力端子名、出力端子名を文字列で指定します。

#### set_buffer_cell_parameter_name(パラメータ名)

バッファの入力端子・出力端子のビット幅を指定するparameterの名前を文字列で指定します。

#### set_instance_name_generator{ブロック}

挿入するバッファのインスタンス名を生成するブロックを設定します。デフォルトは「バッファ名_6桁数字」となります。

ブロックの例：

```ruby
set_instance_name_generator { |net, num| "%s_buf_%04d" % [net.name, num] }
```

この場合、「ネット名_buf_4桁数字」となります。

#### set_net_name_generator{ブロック}

生成するネット名を生成するブロックを設定します。デフォルトは「ネット名_buf」となります。

ブロックの例：

```ruby
set_net_name_generator { |net| "#{net.name}_buf_replaced" }
```

#### insert_buffer_at_instance_port(instance検索パターン,port検索パターン)

指定されたインスタンスの端子の部分(インスタンスの外側)にバッファを挿入します。instance検索パターン,port検索パターンとも、次のいずれかを設定します。

- 文字列

- 正規表現

- 配列(要素は文字列or正規表現)

#### insert_buffer_at_module_port(port検索パターン)

指定されたモジュール端子の部分(モジュール内側)にバッファを挿入します。port検索パターンは次のいずれかを設定します。

- 文字列

- 正規表現

- 配列(要素は文字列or正規表現)

#### check_design

接続チェックを行ないます

#### write_module

モジュールをファイル出力します

## ExtractConnectInfoクラス

モジュール内の接続情報をCSV形式でファイル出力する機能のクラスです。

### スタティック・メソッド

#### new(モジュール名)

接続情報を出力するモジュール名を指定します。引数は文字列、またはVerilogModuleオブジェクトです。

### インスタンス・メソッド

#### write_to_csv(ファイル名)

出力CSVファイル名を指定します。出力フォーマットは次のとおりです。

```text
出力元インスタンス名, 出力端子名, 入力先インスタンス名, 入力端子名, 演算式
```

モジュール端子への接続の場合はインスタンス名は出力されません。

インスタンス端子に定数値や演算式が記述されている場合は、演算式が出力されます。(通常のネット接続では演算式とネット名は等しくなり、演算式は出力されません)

出力側端子のビット幅と入力側端子のビット幅が一致しない場合はビット選択記述が追加されます。

## Obfuscationクラス

トップモジュールを含み階層的に難読化を実行するクラスです。信号名、変数名、インスタンス名、下位階層のモジュール名、ポート名、parameter名を変更します。トップモジュールのポート名、parameter名は変更しません。

### スタティック・メソッド

#### new(モジュール名)

難読化を実行するモジュール名を指定します。引数は文字列、またはVerilogModuleオブジェクトです。

### インスタンス・メソッド

#### set_module_header(文字列)

難読化時に下位階層のモジュール名を変更しますが、引数で指定した文字列を新しいモジュール名の頭に追加します。

#### set_dont_touch(モジュール名)

難読化の対象としないサブモジュール名を指定します。引数は文字列、またはVerilogModuleオブジェクトです。

#### execute

難読化を実行します。

#### newModuleNameList

難読化された変更後のサブモジュール名の配列を返します。

## ConnectionCheckerクラス

`ConnectionChecker`（`lib/v_rtl_composer/operations/ConnectionChecker.rb`）は、単階層または階層横断の RTL 接続チェックを Ruby スクリプトから実行するためのクラスです。CLI ツール [`v-rtl-check-connection`](../vrtl-check.md) の内部エンジンとして使用されます。

### スタティック・メソッド

#### `new(top_module:, rtl_files: [], port_only_files: [], include_dirs: ["."], hierarchical: false, treat_all_parameters_as_arguments: true, verbose: true)`

`ConnectionChecker` オブジェクトを生成します。

- `top_module`: トップモジュール名（文字列）。
- `rtl_files`: 読み込む RTL ファイルパスの配列（単階層モード時はトップファイル以外を自動的に `:port_only, :all_parameter` で読み込みます）。
- `port_only_files`: 常に `:port_only, :all_parameter` で読み込む RTL ファイルパスの配列。
- `include_dirs`: `RtlFile.set_read_directory_path` へ設定するインクルードディレクトリの配列。
- `hierarchical`: `true` の場合は `HierarchicalOperation#check_design`（`set_all_instance_check` 有効）を実行、`false` の場合は `top_module` 単体をチェックします。
- `treat_all_parameters_as_arguments`: `true` の場合 `VerilogSyntaxRule.treat_all_parameters_as_arguments` を有効化します。
- `verbose`: 標準出力への進捗メッセージ表示の有無。

### インスタンス・メソッド

#### `run`

設定された RTL ファイルを読み込み、接続チェックを実行します。`top_module` が見つからない場合は `VerilogImplementationError` を送出します。

## FileListParserクラス

`FileListParser`（`lib/v_rtl_composer/operations/FileListParser.rb`）は、EDA 形式のファイルリスト（`-f`, `-v`, `-y`, `+incdir+`, `+libext+`, `//` コメント, `$VAR`/`${VAR}` 環境変数展開）を解析するクラスです。

### スタティック・メソッド

#### `FileListParser.collect_dir_hdl_files(dir)`

`dir` 内の HDL ファイル（`.v`, `.sv`, `.vhd`, `.vhdl`）をソート済み配列で返します。

### インスタンス・メソッド

#### `parse(flist_path)`

`flist_path` を解析し（ネストされた `-f` も再帰展開）、`:files`, `:library_files`, `:include_dirs` の 3 キーを持つ Hash を返します。

## ヘルパーメソッド

helper_method.rbに定義されています。煩雑なクラス生成手続きをラップして使いやすくしたもので、スクリプトや接続情報記述を見やすくするために使います。

### スクリプトを見やすくするメソッド

#### BitRange(左端, 右端)

ModulePortの定義を記述する時などに使います。戻り値はBitRangeDefinitionオブジェクトです。

#### read_verilog_string(文字列)

文字列のVerilog記述を構文解析します。

解析可能な構文はモジュールの構成要素です。module～endmoduleブロック,
端子/変数宣言,　assign文、インスタンス文, alwaysブロック,
generateブロックなどで、戻り値はそれぞれに対応するオブジェクトです。

文字列中に複数個のモジュール構成要素が含まれている場合は、対応するオブジェクトの配列が戻り値になります。

#### verilog_expression(文字列)

文字列のVerilog記述の式を構文解析します。解析可能な構文は代入文の右辺に記述できる式です。戻り値は、Expression継承クラスのオブジェクトです。

左辺式(代入可能式)を生成するには、verilog_expression()で構文解析後に、LhsExpression.convert()を使います。

### 接続情報を見やすくするメソッド

TopGeneratorConnectInfoのオブジェクト生成をラップしており、TopGenerator.generate()メソッドの引数に使います。詳細はgenerate()の[Connection,,,]を参照してください。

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

## Operations & Helpers ファイル全体説明

Operations 層および Helpers 層（`lib/v_rtl_composer/operations/`, `lib/v_rtl_composer/helpers/`）に属するソースファイルのクラス構成を以下に示します。

### `BufferInsertion.rb` (`lib/v_rtl_composer/operations/BufferInsertion.rb`)

#### BufferInsertion

バッファ挿入機能(オペレーションクラス)を実装しているクラスです。

### `HierarchicalInstance.rb` (`lib/v_rtl_composer/operations/HierarchicalInstance.rb`)

#### HierarchicalInstance

階層インスタンスを表すクラスです。いくつかのオペレーションクラスで使用しています。

### `HierarchicalOperation.rb` (`lib/v_rtl_composer/operations/HierarchicalOperation.rb`)

#### HierarchicalOperation

階層的な接続チェック等の機能を提供するクラスです。いくつかのオペレーションクラスのベースとなっています。

### `HierarchicalThroughPort.rb` (`lib/v_rtl_composer/operations/HierarchicalThroughPort.rb`)

#### HierarchicalThroughPort

下位階層のネットを上位階層まで引き上げる機能を実現するクラスです。(オペレーションクラス)

### `ModuleRefactoring.rb` (`lib/v_rtl_composer/operations/ModuleRefactoring.rb`)

#### ModuleRefactoring

階層リファクタリング機能(オペレーションクラス)を実装しているクラスです。

### `TopGenerator.rb` (`lib/v_rtl_composer/operations/TopGenerator.rb`)

#### TopGenerator

トップモジュール生成機能(オペレーションクラス)を実装するクラスです。

### `TopGeneratorConnectInfo.rb` (`lib/v_rtl_composer/operations/TopGeneratorConnectInfo.rb`)

#### TopGeneratorConnectInfo

トップモジュール生成機能(オペレーションクラス)で入力する接続情報を扱うためのクラスです。このクラスは直接は使わず、helper_method.rbでラップして使っています。

### `helper_method.rb` (`lib/v_rtl_composer/helpers/helper_method.rb`)

複数なクラス生成手続き等をラップして使いやすくする(読みやすくする)メソッドを記述しています。

### `library.rb` (`lib/v_rtl_composer/library.rb（互換シム。メインエントリは lib/v_rtl_composer.rb）`)

全ライブラリを読み込む(require)記述です。
