# 概要と設計思想（Overview & Design Philosophy）

[English](../overview.md) | **日本語**

* Copyright (c) 2017-2026 Junichiro Minamitani
* Supported by Verification Technology Inc.

[← ドキュメント目次へ戻る](./index.md)

---

## 従来のアセンブリフローの課題

従来の SoC インテグレーションツールは多くの場合、**メタデータ主導（metadata-first）** のワークフローを前提としており、設計者がモジュールのポート定義や結線情報をスプレッドシート（Excel）に記述し、IP-XACT XML へ変換したうえで RTL を生成する構成をとります。

標準化を目的としたこのアプローチは、日々の活発な RTL 開発において大きな摩擦を生み出します。

1. **情報源（Source of Truth）の分断**: 手書き RTL・Excel シート・生成された XML の整合性を常に保ち続ける必要があります。
2. **バージョン管理との相性の悪さ**: バイナリ形式や書式依存のスプレッドシートでは、意味のある `git diff`・コードレビュー・ブランチマージが困難になります。
3. **遅いイテレーションと煩雑な ECO**: ポートを 1 本追加したり、サブシステム間にバッファを挿入したりするだけでも、数行のコード修正ではなく複数の再生成ステップを経由する必要があります。

---

## V-RTL Composer のアプローチ：Code-First & Correct-by-Construction

V-RTL Composer は、**RTL 設計者による、RTL 設計者のためのツール**として設計されています。重い中間フォーマットを押し付けるのではなく、Verilog RTL そのものを一次データモデルとして扱い、構造化された Ruby オブジェクトとして操作できるようにします。

| 観点 | Excel + IP-XACT フロー | V-RTL Composer フロー |
| :--- | :--- | :--- |
| **一次入力** | Excel スプレッドシート / XML | 既存の Verilog RTL + Ruby DSL |
| **バージョン管理（`git diff`）** | 困難・可読性が低い | クリーンな行単位テキスト差分 |
| **ECO / リファクタリング** | 低速（Excel → XML → RTL） | 即時（スクリプトによる階層操作） |
| **接続検証** | 遅延（全体生成後に実施） | 即時（Ruby API または `v-rtl-check-connection` CLI） |

### アーキテクチャ上の強み

V-RTL Composer は RTL ソースコードを単なるテキストではなく、評価済みパラメータ環境やネット接続情報を持つ構造化 Ruby オブジェクト（AST）として解析・保持するため、RTL 設計・SoC インテグレーションにおいて次の 3 つの強みを発揮します。

1. **Ruby の表現力をそのままインテグレーション記述に活用できる**:
   AXI や APB などのバス仕様定義、命名規則、繰り返し処理、正規表現によるポート一括検索、JSON/CSV からのデータ駆動生成などを、独自スクリプト言語を新たに覚えることなく Ruby で記述できます。
2. **AST レベルの静的整合性検証**:
   モジュール・ポート・パラメータ・インスタンス・ネット・式がすべてコアオブジェクト（`VerilogModule`, `ModulePort`, `Instance`, `Connection` 等）として保持されるため、パラメータ評価やビット幅解決を行ったうえで、未接続ポート・未駆動ネット・多重駆動・ビット幅不整合を生成／リファクタリング直後に検出できます。
3. **3層構成による高い拡張性**:
   - **Core 層**（`lib/v_rtl_composer/core/`）: 静的 RTL モデル、Verilog/VHDL/SystemC パーサ・ライタ、最小限の整合性操作。
   - **Operations 層**（`lib/v_rtl_composer/operations/`）: Top インテグレーション、階層リファクタリング、バッファ挿入、下位ネット引き出し、接続チェック、CSV 出力、難読化などの実処理ロジック。
   - **Helpers 層**（`lib/v_rtl_composer/helpers/`）: `start_InstancePort`, `generate_Net`, `change_name`, `BitRange`, `BitSelect` など、記述量を抑えるための DSL ラッパ。

---

## テンプレートエンジン（ERB 等）との相乗効果

V-RTL Composer は、意図的に**テンプレートエンジンを内蔵していません**。代わりに、性質の異なる 2 つの責務を明確に分離しています。

* **テキスト生成（職人の役割 — 例: ERB）**: 規則的な繰り返しロジックやカスタムバスラッパなど、柔軟でパラメトリックな RTL コード生成を担当します（例: マスタ／スレーブ数・FIFO 深さ・アドレスマップが可変の AXI インターコネクトやバスモデルを `.v.erb` → `.v` で生成）。
* **構造整合性の担保（設計監理の役割 — V-RTL Composer）**: 生成・記述された RTL を読み込み（`RtlFile.read`）、階層間の結線管理（`TopGenerator` / `ModuleGenerator`）やリファクタリング・バッファ挿入を実行し、`check_design` や `ConnectionChecker` によって構造エラー（未接続ポート・ビット幅不整合など）がゼロであることを保証します。

このように責務を分離することで、**テンプレートによる高い柔軟性**と**構造チェックによる確実な正しさ**を両立できます。

組み合わせの典型例：

```ruby
require "erb"
require "v_rtl_composer"
include VRtlComposer

# 1. ERBテンプレートからパラメトリックなインターコネクトRTLを生成
template = File.read("AXIC.v.erb")
File.write("generated_RTL/AXIC.v", ERB.new(template, trim_mode: "-").result(binding))

# 2. 生成RTLと既存サブモジュールをV-RTL Composerへ読み込み
RtlFile.set_read_directory_path(["./generated_RTL", "./submodules"])
RtlFile.set_write_directory("./generated_RTL")
["AXIC.v", "SubModuleA.v", "SubModuleB.v"].each { |f| RtlFile.read(f) }

# 3. Topモジュールの組み上げと接続チェックを実行
gen = ModuleGenerator.new
gen.generate([
  "DUTTOP",
  [Instance, "AXIC", "u_axic"],
  [Instance, "SubModuleA", "u_sub_a"],
  # ... 接続ルール ...
])
```

このように役割を分離することで、テンプレート側はマイクロアーキテクチャ記述に専念でき、サブシステム全体の結線整合性は V-RTL Composer が担保できます。実行可能な AXI4 連携サンプルは [`samples/02_axi4_erb_integration/`](../../samples/02_axi4_erb_integration/README.md) を参照してください。

---

## このライブラリでできること

このライブラリは大きくオペレーションクラス群とコアクラス群から構成されており、オペレーションクラスでは次のような機能を実現しています。

- Topモジュールのインテグレーション(RTL生成)
- 電源ドメインなどに合わせた階層のリファクタリング
- バッファ等の挿入
- 下位階層ネットの最上位階層まで引き出し
- 難読化

コアAPIを使ってオペレーションクラスの機能を実装することができます。

---

## オペレーションクラス一覧の概要

各クラスのメソッド仕様と詳細な使い方は [Operations & Helper API リファレンス](./api-reference/operations.md) を参照してください。

- **`TopGenerator`**: Topモジュールのインテグレーション機能のクラスです。
- **`TopGeneratorConnectInfo`**: Topモジュールのインテグレーションの入力情報(接続情報)を記述するためのクラスです。ヘルパーメソッドでラップされており、クラスをそのまま使うことはありません。
- **`HierarchicalInstance`**: 階層インスタンス名を表現するクラスです。
- **`HierarchicalOperation`**: 階層処理の共通クラスです。
- **`ModuleGenerator`**: 複数のTopモジュールを一括してインテグレーションするクラスです。
- **`ModuleRefactoring`**: 階層リファクタリング機能のクラスです。複数のインスタンスを集めて一つのモジュールにまとめます。
- **`HierarchicalThroughPort`**: 下位階層ネット引き出し機能のクラスです。下位階層にあるネットを一番上の階層まで端子を引き上げます。
- **`BufferInsertion`**: バッファ挿入機能のクラスです。モジュール端子の部分やモジュール・インスタンスの端子部分にバッファ(モジュール・インスタンス)を挿入する機能です。
- **`ExtractConnectInfo`**: モジュール内の接続情報をCSV形式でファイル出力する機能のクラスです。
- **`Obfuscation`**: トップモジュールを含み階層的に難読化を実行するクラスです。信号名、変数名、インスタンス名、下位階層のモジュール名、ポート名、parameter名を変更します。トップモジュールのポート名、parameter名は変更しません。
- **`ConnectionChecker` / `FileListParser`**: ファイルリスト解析および単階層／階層横断の RTL 接続チェックを実行するクラスです（CLI ツール [`v-rtl-check-connection`](./vrtl-check.md) の内部エンジン）。

---

## 次のステップ

* [はじめに（Getting Started）](./getting-started.md) — インストール・基本的な流れ・サンプルスクリプト
* [RTL 対応仕様・制限事項](./compatibility.md) — 対応 HDL 仕様と制限事項
* [Operations & Helper API リファレンス](./api-reference/operations.md) — オペレーション・DSL の詳細
* [Core API リファレンス](./api-reference/core.md) — コア AST・ファイル I/O の詳細
