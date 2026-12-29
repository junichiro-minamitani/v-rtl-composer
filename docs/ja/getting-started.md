# はじめに（Getting Started）

[English](../getting-started.md) | **日本語**

* Copyright (c) 2017-2026 Junichiro Minamitani
* Supported by Verification Technology Inc.

[← ドキュメント目次へ戻る](./index.md)

---

## 動作要件とインストール

### 動作要件

- **Ruby 3.0 以降**（Ruby 3.3 にて動作確認済み）

### RubyGems からのインストール

```bash
gem install v_rtl_composer
```

### ローカルリポジトリから直接実行する場合

Gem をインストールせずリポジトリから直接実行する場合：

```bash
ruby -Ilib -rv_rtl_composer your_script.rb
```

Ruby スクリプト内で読み込む場合：

```ruby
require "v_rtl_composer"
include VRtlComposer # クラス群と DSL ヘルパー関数をスコープへ展開
```

> **名前空間の分離**: すべてのクラス・モジュール・DSL ヘルパー（`VRtlComposer::DSL`）は `module VRtlComposer` 配下に定義されており、`require "v_rtl_composer"` だけではグローバル空間を汚染しません。スクリプトを簡潔に書きたい場合は `include VRtlComposer` を記述し、明示修飾したい場合は `VRtlComposer::ModuleGenerator.new` のように呼び出してください。
>
> **旧スクリプト向け互換メモ**: `lib/v_rtl_composer/library.rb` に互換シムを用意しており、`v_rtl_composer` を読み込んだうえでトップレベルに `include VRtlComposer` を実行します。

---

## 基本的な流れ

V-RTL Composer を用いたスクリプトは、通常 `ModuleGenerator` を使った次の 4 ステップで構成します。

```ruby
require "v_rtl_composer"
include VRtlComposer

# 1. 入力検索ディレクトリと出力先ディレクトリを設定
RtlFile.set_read_directory_path(["./rtl"])
RtlFile.set_write_directory("./output")

# 2. 既存 RTL モジュールを読み込み（:port_only で内部ロジックの解析を省略可能）
RtlFile.read("FIFO.v", :port_only)
RtlFile.read("REG.v", :port_only)

# 3. 宣言的な Ruby DSL でモジュール構成・接続ルールを記述
commands = [
  ["MY_TOP",
    [ModulePort, [[:input, "clk"], [:input, "reset"]]],

    [Instance, "FIFO", "u_fifo"],
    [Instance, "REG",  "u_reg"],

    # インスタンスポート間を明示的に接続（式変換も指定可能）。
    # Connection 記述では、インスタンス名・インスタンスポート名・モジュールポート名を
    # 正規表現（Regexp）で一括指定でき、モジュールポートの自動生成も可能です
    # （generate_ModulePort や空きポートの自動トップ引き出し）。
    [Connection, start_InstancePort("u_reg", "enable"), generate_Net,
                 find_InstancePort("u_fifo", "write", change_expression { |net| "#{net.name}[0]" })],

    # 正規表現に一致する未使用入力への固定値設定・明示的なオープン指定
    [Connection, start_InstancePort("u_reg", /mode/),  set_all_bit(0)],
    [Connection, start_InstancePort("u_fifo", "full"), leave_open],
  ],
]

# 4. ModuleGenerator を実行
#    リンク、同名ポート（clk / reset 等）の自動接続、残りの空きポートの
#    トップ引き出し、MY_TOP.v 出力、静的接続チェック（check_design）を一括実行します。
gen = ModuleGenerator.new
commands.each { |cmd| gen.generate(cmd) }

# （任意）ポート間接続情報を CSV で出力
ExtractConnectInfo.new("MY_TOP").write_to_csv("./output/connect_info.csv")
```

> **補足**: `ModuleGenerator` は内部で `TopGenerator` を呼び出しており、デフォルトで同名ポートの自動接続および空きポートの自動トップ引き出しを行います。これらを無効にしたい場合は `set_skip_auto_instance_port_connection` / `set_skip_auto_module_port_generation` を指定してください。より細かな低レベル制御が必要な場合は [`TopGenerator`](./api-reference/operations.md#topgeneratorクラス) を直接利用することもできます。

Ruby スクリプトを書かずにコマンドラインから接続チェックだけを実行したい場合は、[`v-rtl-check-connection` CLI ガイド](./vrtl-check.md) を参照してください。

---

## サンプル

`samples/` ディレクトリに配置されたサンプルスクリプトと実行方法を説明します。

### ディレクトリ構成

```text
samples/
├── shared/
│   ├── bus_spec.rb                     # 共通 AXI3/AXI4・APB バス仕様記述
│   └── axic/                           # 共通 AXI4 インターコネクト ERB テンプレート＆RTL プリミティブ
├── sample_data/
│   └── RTL/                            # サンプル入力 RTL ファイル群
├── 01_basic_usage/
│   ├── 01_generate_submodules.rb       # Step 1: サブモジュール雛形生成
│   ├── submodules_spec.rb              # Step 1 DSL（サブモジュールのポート定義）
│   ├── 02_generate_top.rb              # Step 2: トップモジュール統合・CSV 出力
│   └── top_spec.rb                     # Step 2 DSL（ATOP のインスタンス・結線）
├── 02_axi4_erb_integration/
│   ├── 01_generate_axic.rb             # Step 1: ERB による AXI4 インターコネクト生成＆接続チェック
│   ├── 02_generate_dut.rb              # Step 2: ERB AXI4 マスタ／スレーブ生成＋DUTTOP 統合
│   ├── axic_config.rb                  # AXI4 インターコネクト・スレーブ設定パラメータ
│   ├── dut_spec.rb                     # Step 2 DSL（4M×2S AXI4 サブシステム定義）
│   ├── templates/                      # AxiBusMaster / AxiBusSlave 用 ERB テンプレート
│   └── submodules/                     # 補助 Verilog サブモジュール群
├── 03_obfuscation/
│   └── obfuscate_rtl.rb                # 階層的 RTL 難読化サンプル（Obfuscation）
├── 04_connection_check/
│   ├── design.f                        # EDA 形式ファイルリストのサンプル
│   └── run_check.sh                    # v-rtl-check-connection CLI 実行サンプル
└── 05_other_samples/
    ├── buffer_insertion.rb             # バッファ挿入サンプル
    ├── hierarchical_through_port.rb    # 下位階層ネット引き出しサンプル
    ├── rebuild_structure.rb            # 階層リファクタリングサンプル
    ├── expand_generate_block.rb        # generate ブロック展開サンプル
    ├── parse_signal_list_hier.rb       # 階層信号・クロスリファレンス JSON 出力
    ├── parse_parameter.json            # parse_signal_list_hier.rb 用設定 JSON
    ├── parse_signal_list.rb            # 単一モジュール信号・インスタンス一覧出力
    └── legacy/
        └── top_module_generation.rb    # 旧形式の参照サンプル（TopGenerator 直接利用）
```

### サンプル一覧

#### 基本的な使い方（`samples/01_basic_usage/`）

- **Step 1（`01_generate_submodules.rb` + `submodules_spec.rb`）**: 共通の AXI / APB バス仕様（`samples/shared/bus_spec.rb`）および共通クロック／リセット／モードポートから、サブモジュールの雛形 RTL（`A0`〜`A3`, `AXIMBUF`, `REG`）を生成します。
- **Step 2（`02_generate_top.rb` + `top_spec.rb`）**: 生成したサブモジュール群と既存の `FIFO.v` を `:port_only` モードで読み込み、`ModuleGenerator` でトップモジュール `ATOP` のインスタンス配置・結線・接続チェックを行い、`ExtractConnectInfo` で接続情報を CSV 出力します。

#### AXI4 ERB 連携インテグレーション（`samples/02_axi4_erb_integration/`）

- **Step 1（`01_generate_axic.rb`）**: Ruby 標準の `ERB` で `samples/shared/axic/AXIC.v.erb` から 4 マスタ × 2 スレーブ構成の **AXI4** インターコネクト（`AXIC.v`）を生成し、V-RTL Composer で静的接続チェックを実行します。
- **Step 2（`02_generate_dut.rb` + `dut_spec.rb`）**: ERB テンプレートからパラメトリックな AXI4 マスタ／スレーブ RTL を生成し、`ModuleGenerator` と正規表現による AXI4 一括結線（`axi_port(false)`）で `DUTTOP.v` を組み上げ、接続チェックおよび `connect_info.csv` 出力を行います。

#### 階層的 RTL 難読化（`samples/03_obfuscation/`）

- `obfuscate_rtl.rb`: `Obfuscation` を用いて `FIFO3` および下位モジュール `FIFO` を階層的に難読化します。トップモジュールのポートとパラメータは維持しつつ、内部信号・関数・`generate` ラベル・インスタンス・下位モジュールをリネームし、`rename_map.json` を出力します。

#### 接続チェック CLI（`samples/04_connection_check/`）

- `design.f` + `run_check.sh`: `v-rtl-check-connection` CLI ツールを使った RTL 接続チェックの使用例です。単階層チェック（`--port_only`）およびファイルリストを用いた階層横断チェック（`-a -f design.f`）の両方を収録しています。

#### その他のサンプル（`samples/05_other_samples/`）

- `buffer_insertion.rb`: `BufferInsertion` を用いてモジュールポートやインスタンスポートにバッファ（`BUFWRAP`）を挿入するサンプルです。
- `hierarchical_through_port.rb`: `HierarchicalThroughPort` を用いて下位階層にあるネットを最上位階層まで引き上げるサンプルです。変更対象モジュールが複数インスタンスされている場合は別名コピー（uniquify）してから変更します。
- `rebuild_structure.rb`: `ModuleRefactoring` を用いた階層リファクタリングの例です。複数のインスタンスを集めて一つのモジュールにまとめます（電源ドメイン対応モジュールの自動生成などを想定）。変更対象モジュールが複数インスタンスされている場合は別名コピーしてから変更します。
- `expand_generate_block.rb`: パラメータ値を上書きした状態で `generate` ブロック記述を展開する例です（`expandGenerateBlock`）。
- `parse_signal_list_hier.rb` + `parse_parameter.json`: モジュール階層を解析し、ポート・信号・インスタンス・信号クロスリファレンス情報を JSON ファイルへ出力します。
- `parse_signal_list.rb`: モジュールを解析して `generate` ブロックを展開し、ポート・変数・インスタンス一覧を標準出力へ表示します。
- `legacy/top_module_generation.rb` *（旧形式・参考用）*: `TopGenerator` を直接呼び出す旧トップモジュール生成サンプルです（`OutputMux` / `InputDemux` 生成やインライン HDL マージの例を含む）。現在は内部から `TopGenerator` を呼び出す `ModuleGenerator`（`samples/01_basic_usage/`）の利用を推奨しており、本ファイルは参考用として残しています。

### 実行方法

リポジトリルート（または各サンプルディレクトリ内）から実行できます。

```bash
# 基本的な使い方（Step 1: サブモジュール雛形生成 → Step 2: トップ統合・結線）
ruby samples/01_basic_usage/01_generate_submodules.rb
ruby samples/01_basic_usage/02_generate_top.rb

# AXI4 ERB ＋ V-RTL Composer 連携（Step 1: AXIC 生成 → Step 2: DUTTOP 統合）
ruby samples/02_axi4_erb_integration/01_generate_axic.rb
ruby samples/02_axi4_erb_integration/02_generate_dut.rb

# 階層的 RTL 難読化サンプル
ruby samples/03_obfuscation/obfuscate_rtl.rb

# CLI 接続チェックサンプル
./samples/04_connection_check/run_check.sh

# その他の機能サンプル
ruby samples/05_other_samples/buffer_insertion.rb
ruby samples/05_other_samples/hierarchical_through_port.rb
ruby samples/05_other_samples/rebuild_structure.rb
ruby samples/05_other_samples/expand_generate_block.rb
ruby samples/05_other_samples/parse_signal_list_hier.rb samples/05_other_samples/parse_parameter.json
ruby samples/05_other_samples/parse_signal_list.rb

# 旧 TopGenerator 参照サンプル
ruby samples/05_other_samples/legacy/top_module_generation.rb
```

生成された Verilog HDL・CSV・JSON ファイルは、各サンプルディレクトリ直下の `output/` サブディレクトリ（例: `samples/01_basic_usage/output/01_generate_submodules/`, `samples/01_basic_usage/output/02_generate_top/`, `samples/02_axi4_erb_integration/output/02_generate_dut/`）へ出力されます。各スクリプトは出力ディレクトリを自動作成し、ローカルの `lib/` が存在する場合はそこから `v_rtl_composer` を読み込みます（存在しない場合はインストール済み Gem を使用します）。

---

## 次のステップ

* [RTL 対応仕様・制限事項](./compatibility.md)
* [接続チェック CLI（`v-rtl-check-connection`）](./vrtl-check.md)
* [Operations & Helper API リファレンス](./api-reference/operations.md)
* [Core API リファレンス](./api-reference/core.md)
