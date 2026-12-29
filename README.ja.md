# V-RTL Composer

[English](README.md) | **日本語**

**V-RTL Composer** は、RTL 設計（Verilog HDL / VHDL / SystemC）の解析・組上げ・リファクタリング・変換・接続検証を行うための Ruby ライブラリおよび CLI ツールキットです。

* Copyright (c) 2017-2026 Junichiro Minamitani
* Supported by Verification Technology Inc.
* License: [MIT](LICENSE)

## 概要と設計思想

### 従来の組上げフローの課題

従来のSoC組上げツールは多くの場合、**メタデータ主導（metadata-first）** のワークフローを前提としており、設計者がモジュールのポート定義や結線情報をスプレッドシート（Excel）に記述し、IP-XACT XML へ変換したうえで RTL を生成する構成をとります。

標準化を目的としたこのアプローチは、日々の RTL 開発において様々な問題を生み出します。

1. **情報源（Source of Truth）の分断**: 手書き RTL・Excel シート・生成された XML の整合性を常に保ち続ける必要があります。
2. **バージョン管理との相性の悪さ**: バイナリ形式や書式依存のスプレッドシートでは、意味のある `git diff`・コードレビュー・ブランチマージが困難になります。
3. **遅いイテレーションと煩雑な ECO**: ポートを 1 本追加したり、サブシステム間にバッファを挿入したりするだけでも、数行のコード修正ではなく複数の再生成ステップを経由する必要があります。

### V-RTL Composer のアプローチ：Code-First & Correct-by-Construction

V-RTL Composer は、**RTL 設計者による、RTL 設計者のためのツール**として設計されています。重い中間フォーマットを押し付けるのではなく、Verilog RTL そのものを一次データモデルとして扱い、構造化された Ruby オブジェクトとして操作できるようにします。

| 観点 | Excel + IP-XACT フロー | V-RTL Composer フロー |
| :--- | :--- | :--- |
| **一次入力** | Excel スプレッドシート / XML | 既存の Verilog RTL + Ruby DSL |
| **バージョン管理（`git diff`）** | 困難・可読性が低い | クリーンな行単位テキスト差分 |
| **ECO / リファクタリング** | 低速（Excel → XML → RTL） | 即時（スクリプトによる階層操作） |
| **接続検証** | 遅延（全体生成後に実施） | 即時（Ruby API または `v-rtl-check-connection` CLI） |

### テンプレートエンジン（ERB 等）との相乗効果

V-RTL Composer は、意図的に**テンプレートエンジンを内蔵していません**。代わりに、性質の異なる 2 つの責務を明確に分離しています。

* **テキスト生成（職人の役割 — 例: ERB）**: 規則的な繰り返しロジックやカスタムバスラッパなど、柔軟でパラメトリックな RTL コード生成を担当します。
* **構造整合性の担保（設計監理の役割 — V-RTL Composer）**: 生成・記述された RTL を解析し、階層間の結線管理やリファクタリングを実行し、構造エラー（未接続ポート・ビット幅不整合など）がゼロであることを保証します。

このように責務を分離することで、**テンプレートによる高い柔軟性**と**構造チェックによる確実な正しさ**を両立できます。

## 主な機能

* **トップモジュール組上げ**: 簡潔な Ruby DSL により、トップモジュールおよび複数階層の RTL モジュールを一括生成します（`TopGenerator`, `ModuleGenerator`）。インスタンス名・インスタンスポート名・モジュールポート名の**正規表現による一括指定**、**モジュールポートの自動生成**、ネット名変換・ビットばらしに対応し、大規模バスの結線を簡潔に記述できます。
* **接続検証（CLI / API）**: EDA ファイルリスト（`-f` / `-y` / `+incdir+`）や `--port_only` モードに対応した `v-rtl-check-connection` CLI および Ruby API（`ConnectionChecker`）により、商用ツールライセンス不要で高速な単階層・全階層横断の接続チェックを実行でき、CI にも容易に組み込めます。
* **階層的 RTL 難読化**: トップモジュールのポート名・パラメータ名はそのまま維持しつつ、内部の信号名・変数名・インスタンス名・下位モジュール名・下位ポート名・下位パラメータ名を AST ベースで階層横断的に難読化します（`Obfuscation`）。
* **階層リファクタリング**: 階層をまたいで複数インスタンスを新しいサブモジュールへ集約し（電源ドメイン分割など）、複数回インスタンス化されたモジュールは自動で別名複製（uniquify）します（`ModuleRefactoring`）。
* **下位階層ネットの引き出し**: FPGA デバッグ（ILA 接続）やシミュレーション観測などのために、深い下位階層内部のネットを最上位モジュールのポートまで自動 uniquify 付きで引き上げます（`HierarchicalThroughPort`）。
* **バッファ挿入**: ポート名や正規表現で指定したモジュールポート／インスタンスポートへ、パラメータ付きバッファセルを一括挿入します（`BufferInsertion`）。
* **接続情報の CSV 出力（`RTL → CSV`）**: ポート間接続情報を CSV へ自動抽出し（`ExtractConnectInfo`）、設計レビューやドキュメント作成に活用できます。従来の「Excel → RTL」を逆転するワークフローを実現します。
* **マルチ言語 RTL サポート**: Verilog HDL（読込／出力）、VHDL（読込／出力）、SystemC（`SC_MODULE` ポート読込）をサポートします。

## クイックスタート

### 動作要件

* Ruby >= 3.0

### インストール

```bash
gem install v_rtl_composer
```

ローカルリポジトリから直接実行する場合：

```bash
ruby -Ilib -rv_rtl_composer your_script.rb
```

### CLI による接続チェック

```bash
v-rtl-check-connection -a -i ./rtl TopModule top_module.v sub_a.v sub_b.v
```

## ドキュメント

[ドキュメント目次（日本語）](docs/ja/index.md) または [Documentation Index (English)](docs/index.md) から参照するか、各トピックへ直接移動してください。

* [概要と設計思想（ERB ワークフロー含む）](docs/ja/overview.md)
* [はじめに・サンプルスクリプト](docs/ja/getting-started.md)
* [RTL 対応仕様・制限事項](docs/ja/compatibility.md)
* [接続チェック CLI（`v-rtl-check-connection`）](docs/ja/vrtl-check.md)
* [Operations & Helper API リファレンス](docs/ja/api-reference/operations.md)
* [Core API リファレンス](docs/ja/api-reference/core.md)

## リポジトリ構成

```text
lib/
├── v_rtl_composer.rb                 # メインエントリポイント
└── v_rtl_composer/
    ├── version.rb                    # Gem バージョン定義
    ├── core/                         # RTL パーサ・AST モデル・ファイル I/O（Verilog / VHDL / SystemC）
    ├── operations/                   # RTL 生成・リファクタリング・検証などの高レベル処理
    └── helpers/                      # 簡潔な記述のための DSL ヘルパーメソッド群
bin/
└── v-rtl-check-connection            # RTL 接続チェック用 CLI ツール
samples/
├── shared/                           # 共通 AXI3/AXI4・APB バス仕様および AXI4 インターコネクト資産
├── sample_data/                      # サンプル入力 RTL ファイル群
├── 01_basic_usage/                   # 複数モジュール生成サンプル（ModuleGenerator + 分離 DSL）
├── 02_axi4_erb_integration/          # ERB ＋ V-RTL Composer による AXI4 インターコネクト＆サブシステム統合
├── 03_obfuscation/                   # 階層的 RTL 難読化サンプル（Obfuscation）
├── 04_connection_check/              # v-rtl-check-connection CLI 使用サンプル
└── 05_other_samples/                 # バッファ挿入・階層リファクタリング・ネット引き出し・解析・旧参照サンプル
test/                                 # Minitest 自動テストスイート
docs/                                 # ドキュメント（英語・日本語）
```

## ライセンス

[MIT License](LICENSE) の下で公開されています。
