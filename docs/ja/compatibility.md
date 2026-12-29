# RTL 対応仕様・制限事項（Compatibility）

[English](../compatibility.md) | **日本語**

* Copyright (c) 2017-2026 Junichiro Minamitani
* Supported by Verification Technology Inc.

[← ドキュメント目次へ戻る](./index.md)

---

## 入力RTL仕様

このライブラリは、論理合成に通常使われるレベルのRTL記述に対応しており、Verilogファイル入力/出力、VHDLファイル入力・出力、SystemCファイル入力が可能です。

また、このライブラリは、RTLファイル読み込み時に端子定義部分のみを読み込む(端子定義部分以外は無視する)ことも可能です。

> **Vivado Block Design に関する注意**: 本バージョンでは Vivado Block Design（`.bd` / `.bxml` / `.xci`）は**非サポート**です。

### デフォルト認識拡張子（`RtlFile`）

| 言語 | デフォルト拡張子 | 入出力 |
| :--- | :--- | :--- |
| Verilog / SystemVerilog | `.v`, `.sv`, `.vp`（includeファイル: `.vh`, `.svh`, `.inc`, `.h`） | 入力 / 出力 |
| VHDL | `.vhd`, `.vhdl` | 入力 / 出力 |
| SystemC | `.sc`, `.cpp`（`RtlFile.set_systemc_file_extensions` で変更可） | 端子のみ入力 |

---

## 対応仕様

### Verilog記述

1. `module` 定義
2. `parameter` / `port` 定義は旧仕様/2001仕様の両対応
3. 変数/ネット定義: `reg`, `wire`, `integer`, `genvar`
4. `assign` 文, module instance 文, `always` ブロック, `task` / `function` 定義, `generate` ブロック, `defparam` 文
5. `if` 文, `for` 文, `case` 文、代入文
6. 演算子: `!`, `~`, `*`, `**`, `/`, `%`, `+`, `-`, `<<`, `>>`, `<<<`, `>>>`, `<`, `<=`, `>`, `>=`, `==`, `!=`, `===`, `!==`, `&`, `^`, `|`, `&&`, `||`, `?:`
7. コンパイラ指示: `` `define ``, `` `undef ``, `` `ifdef ``, `` `ifndef ``, `` `else ``, `` `endif ``, `` `include ``（ただし、`` `timescale ``, `` `begin_keywords ``, `` `end_keywords `` は単純に無視します）
8. コメント: `//`, `/* ... */`（`/* ... */` のコメントはネスティングに対応しています）

#### 注意事項

- このライブラリはRTLファイル読み込み時にコメント削除・ifdef処理・includeファイル展開・マクロ置き換え・遅延記述削除等を実行しますので、読込後に出力したRTLファイルにはこれらの記述は含まれません。
- このライブラリはRTLファイル中の `//skip_section_begin` ～ `//skip_section_end` で囲まれた行は読み込みを行いません。

### VHDL記述

1. `entity` 定義, `architecture` 定義, `package` 定義
2. 変数の種類は、`signal`, `variable`, `constant`。
3. 変数の型は、`std_logic`、`std_logic_vector`、ユーザー定義型。`type` 文、`subtype` 文で配列型、列挙型、レコード型、範囲型を指定可能。
4. `library` 文, `use` 文。ユーザー独自 package を使用する場合は、事前に package を読み込んでおく必要があります。
5. `component` 文、代入文、`process` 文、component instance 文、`function` 定義、`type` 文, `subtype` 文、`if` 文、`for` 文、`case` 文、`generate` 文
6. コメント: `--`

### SystemC記述

1. `SC_MODULE` 定義
2. Port種類は、`sc_clk`, `sc_in`, `sc_out`, `sc_inout`
3. 変数/ネット型は、`unsigned`, `sc_bit`, `sc_logic`, `sc_int`, `sc_uint`, `sc_bigint`, `sc_biguint`, `sc_bv`, `sc_lv`, `bool`
4. テンプレートによるビット幅指定
5. `#include`, `#define`, `#ifdef`

---

## 制限事項

### Verilog HDL

#### `inout` 端子

このライブラリは、Verilogファイル入出力と接続チェック、Topモジュールのインテグレーション機能において `inout` 端子は正しく扱うことができます。

しかし、それ以外の機能(階層リファクタリング、階層ネット引き出し、バッファ挿入、難読化等)においては、`inout` 端子の取り扱いは動作未確認です。正しく動かない場合が多いと思われます。

#### `function`

このライブラリは、function呼び出しは引数の `()` が必須で、省略できません。

このライブラリは、`return` 文に非対応です。

このライブラリは、function定義内部で参照しているグローバル変数(`wire`, `reg` 等)の接続チェックは行なわない。このライブラリは、階層リファクタリング機能においてfunction定義内部で参照しているグローバル変数の分割/port生成も正しく動作しない。

#### `task`

このライブラリは、task呼び出しは引数の `()` が必須で、省略できません。

実引数の接続チェックは正しく行なわれない。

定義内部で参照されているグローバル変数(`wire`, `reg` 等)の接続チェックは行なわない。階層リファクタリング機能で当該グローバル変数の分割/port生成も正しく動作しない。

#### `parameter`

parameterの設定値が文字列の場合は無視します。無視する場合でもファイル入力・出力は正常に行います。

#### `defparam`

defparam記述が存在するmodule内のinstanceのparameter設定のみが有効で、下位階層内のinstanceのparameter設定は処理しません。次の例で `Inst0.DATAWIDTH` は有効ですが、`Inst0.ABUF.BUFDEPTH` は無視されます。また、defparamの設定値が文字列の場合も無視します。無視する場合でもファイル入力・出力は正常に行います。

```verilog
ModuleA Inst0 (...);
defparam Inst0.DATAWIDTH = 32;
defparam Inst0.ABUF.BUFDEPTH = 8;
```

次のようにインスタンス定義のところに指定しているパラメータ名と、defparamで指定しているパラメータ名が同一の場合は、defparamの指定を優先します。

```verilog
ModuleA #(.A(1)) Inst0 (...);
defparam Inst0.A = 2;
```

### VHDL

#### 変数名、モジュール名など

読み込み時は、変数名、モジュール名、関数名、型名等は大文字・小文字を区別しません。出力したVHDLは全て大文字に変換されます。

---

## 関連ドキュメント

* [概要（Overview）](./overview.md)
* [はじめに（Getting Started）](./getting-started.md)
* [Core API リファレンス](./api-reference/core.md)
* [Operations & Helper API リファレンス](./api-reference/operations.md)
