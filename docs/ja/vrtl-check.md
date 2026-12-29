# 接続チェック CLI（`v-rtl-check-connection`）

[English](../vrtl-check.md) | **日本語**

* Copyright (c) 2017-2026 Junichiro Minamitani
* Supported by Verification Technology Inc.

[← ドキュメント目次へ戻る](./index.md)

---

## 概要

`v-rtl-check-connection` は、V-RTL Composer に同梱されている RTL 接続チェック用コマンドラインツール（`bin/v-rtl-check-connection`）です。一般的な Lint とは異なり、端子・ネットの接続整合性チェック（未接続端子、未駆動／多重駆動ネット、ビット幅不整合、未定義モジュール／インスタンス検出など）に特化しています。

内部の検証ロジックは Ruby API として `ConnectionChecker` / `FileListParser` クラスに分離されており、スクリプトからも直接利用できます（詳細は [Operations API リファレンス](./api-reference/operations.md#connectioncheckerクラス) を参照）。

---

## 実行方法

```bash
v-rtl-check-connection [オプション] <トップモジュール名またはファイル名> [RTLファイル...]
```

ローカルリポジトリから直接実行する場合：

```bash
./bin/v-rtl-check-connection [オプション] <トップモジュール名またはファイル名> [RTLファイル...]
```

- 最初の位置引数には以下のいずれかを指定します：
  - **トップモジュール名**（例: `ABTOP`）＋後続に RTL ファイル群
  - **トップモジュールのファイル名**（`.v` または `.sv` 拡張子付き。拡張子を除いた名前がトップモジュール名として扱われ、そのファイル自体も読み込み対象になります）
- オプションの位置はどこでも指定可能です（ただし `--port_only` はそれより**後ろ**に書かれたファイル／ファイルリストに適用されます）。

---

## オプション一覧

| オプション | 引数 | 説明 |
| :--- | :--- | :--- |
| `-a`, `--all` | *(なし)* | 下位階層内の接続チェックも階層横断で実行します（省略時はトップモジュール単体のみチェック）。 |
| `-p` | `ファイル名` | 指定したファイルをポート部分のみ読み込みます。`:` で区切って複数指定可能です。 |
| `-i` | `ディレクトリ名` | インクルードパス（`` `include `` 探索先）を追加します。`:` で区切って複数指定可能です。 |
| `-f` | `ファイルリスト名` | ファイルリストを読み込みます。複数回指定可能です。 |
| `-v` | `ファイル名` | ライブラリ HDL ファイルを追加します。 |
| `-y` | `ディレクトリ名` | 指定ディレクトリ内の HDL ファイル（`.v`, `.sv`, `.vhd`, `.vhdl`）をすべて追加します。 |
| `--port_only`, `--port-only` | *(なし)* | このオプションより後ろに指定されたファイル、`-f` ファイルリスト、`-v` ファイル、`-y` ディレクトリをすべてポートのみ読み込み扱いにします。 |
| `--version` | *(なし)* | バージョン番号を表示して終了します。 |
| `-h`, `--help` | *(なし)* | ヘルプを表示して終了します。 |

> **ポートのみ読み込みの挙動**: 単階層チェック時（`-a` なし）は、トップファイル以外の RTL ファイルは自動的に `:port_only, :all_parameter` モードで読み込まれます。`-a` 指定時は、`--port_only` より前のファイルがフル読み込み、後ろのファイル（または `-p` 指定）がポートのみ読み込みになります。

---

## ファイルリストの記述（`-f`）

次のいずれかを 1 行につき 1 件記述します（1 行に複数記述は不可）。`//` によるコメント行および空行は無視され、環境変数（`$VAR` / `${VAR}`）の展開に対応しています。

```text
// コメント行は無視されます
+incdir+${RTL_DIR}/include
-f sub_design.f
-v ${RTL_DIR}/cell_lib.v
-y ${RTL_DIR}/lib_cells
${RTL_DIR}/top.v
${RTL_DIR}/sub_a.v
```

対応ディレクティブ：

- `<HDLファイル名>`: HDL ソースファイル（ファイルリストのあるディレクトリ基準で存在すればそちらを優先し、なければカレントディレクトリ基準で解決）。
- `-f <ファイルリスト名>`: 別のファイルリストを再帰的に読み込み。
- `-v <HDLファイル名>`: ライブラリ HDL ファイルを追加。
- `-y <ディレクトリ名>`: ディレクトリ内の `.v`, `.sv`, `.vhd`, `.vhdl` ファイルを一括追加。
- `+incdir+<ディレクトリ名>[+<ディレクトリ名>...]`: インクルードディレクトリを追加（`+` 区切りで複数指定可）。
- `+libext+<拡張子>`: 読み飛ばします（対象拡張子は `.v`, `.sv`, `.vhd`, `.vhdl` 固定）。

---

## 使用例

### トップモジュール単体の接続チェック

```bash
v-rtl-check-connection ABTOP ABTOP_pre.v --port_only FIFO.v AXIBUF0.v AXIBUF1.v REG.v
```

### ファイルリストを用いた階層横断チェック

```bash
RTL_DIR=./rtl v-rtl-check-connection -a -f design.f ABTOP
```

### 実行可能なサンプル

`samples/sample_data/RTL/` のサンプル RTL を使った実行例が `samples/04_connection_check/` に用意されています。

```bash
./samples/04_connection_check/run_check.sh
```

サンプルファイルリストを指定して CLI を直接実行することもできます：

```bash
./bin/v-rtl-check-connection -a -f samples/04_connection_check/design.f ABTOP
```

### Ruby スクリプトからの呼び出し例

```ruby
require "v_rtl_composer"

parsed = VRtlComposer::FileListParser.new.parse("design.f")
checker = VRtlComposer::ConnectionChecker.new(
  top_module: "ABTOP",
  rtl_files: parsed[:files] + parsed[:library_files],
  port_only_files: [],
  include_dirs: parsed[:include_dirs],
  hierarchical: true
)
checker.run
```

---

## 関連ドキュメント

* [はじめに（Getting Started）](./getting-started.md)
* [RTL 対応仕様・制限事項](./compatibility.md)
* [Operations & Helper API リファレンス](./api-reference/operations.md)
