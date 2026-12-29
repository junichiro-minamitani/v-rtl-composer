# V-RTL Composer ドキュメント

[English](../index.md) | **日本語**

**V-RTL Composer**（Verilog / VHDL / SystemC 向け RTL インテグレーション・リファクタリング・変換・接続チェック Ruby ライブラリ＆CLI ツールキット）のドキュメントです。

* Copyright (c) 2017-2026 Junichiro Minamitani
* Supported by Verification Technology Inc.

## 目次

### ガイド

1. **[概要（Overview）](./overview.md)**
   V-RTL Composer でできること、設計思想・メリット、ERB テンプレートとの組み合わせ、オペレーションクラス一覧の概要。
2. **[はじめに（Getting Started）](./getting-started.md)**
   動作要件・インストール方法、基本的な処理フロー、サンプルスクリプト一覧と実行方法。
3. **[RTL 対応仕様・制限事項（Compatibility）](./compatibility.md)**
   Verilog HDL / VHDL / SystemC の対応文法、コンパイラ指示、注意事項、既知の制限事項。
4. **[接続チェック CLI（`v-rtl-check-connection`）](./vrtl-check.md)**
   コマンドラインの使い方、全オプション、ファイルリスト書式、Ruby API（`ConnectionChecker` / `FileListParser`）。

### API リファレンス

5. **[Operations & Helper API リファレンス](./api-reference/operations.md)**
   `TopGenerator`, `ModuleGenerator`, `HierarchicalInstance`, `HierarchicalOperation`, `ModuleRefactoring`, `HierarchicalThroughPort`, `BufferInsertion`, `ExtractConnectInfo`, `Obfuscation`, `ConnectionChecker`, `FileListParser`、DSL ヘルパーメソッド（`helpers/helper_method.rb`）、および Operations / Helpers クラス全体説明。
6. **[Core API リファレンス](./api-reference/core.md)**
   コアクラス群（`RtlFile`, `VerilogFile`, `VhdlFile`, `VerilogLineReader`, `VerilogObject`, `VerilogModule`、ポート・パラメータ・インスタンス・変数宣言・式・左辺式）の詳細説明、および Core クラス全体説明。

---

## ライブラリ構成（3層アーキテクチャ）

V-RTL Composer は `lib/v_rtl_composer/` 配下で以下の3層に分かれています：

| 層 | パス | 役割 |
| :--- | :--- | :--- |
| **Core** | `lib/v_rtl_composer/core/`（`VHDL/`, `SystemC/` 含む） | 字句・構文解析器、静的 RTL AST モデル、評価環境、ファイル入出力。 |
| **Operations** | `lib/v_rtl_composer/operations/` | Top インテグレーション、複数モジュール一括生成、階層リファクタリング、バッファ挿入、下位ネット引き出し、接続チェック、CSV 抽出、難読化。 |
| **Helpers** | `lib/v_rtl_composer/helpers/` | 接続指定・ビット範囲・文字列 RTL 解析を簡潔に記述するための DSL 関数群。 |

プロジェクトのトップページは [README（日本語）](../../README.ja.md)（[English](../../README.md)）を参照してください。
