# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## コマンド

```bash
# 依存関係インストール
bin/setup

# テスト実行
bundle exec rake spec

# 単一テスト実行
bundle exec rspec spec/cpiconfiles/claude_spec.rb

# Lintチェック
bundle exec rubocop

# テスト + Lint（デフォルトタスク）
bundle exec rake

# ローカルインストール
bundle exec rake install

# インタラクティブコンソール
bin/console

# CLIツール（bin/icon_manager）
bin/icon_manager --data data.json scan --source /path/to/icons
bin/icon_manager --data data.json snapshot --source /path/to/icons
bin/icon_manager --data data.json snapshot show --source /path/to/icons --seq 1
bin/icon_manager --data data.json group list [--sizes 16x16,32x32]
bin/icon_manager --data data.json group select --id N
bin/icon_manager --data data.json group sample --sizes 16x16,32x32
bin/icon_manager --data data.json copy --dest /path/to/dest
bin/icon_manager --data data.json history build
bin/icon_manager --data data.json --format json group list
```

## アーキテクチャ

### 全体像

アイコン画像ファイルを管理するCLI gem。`bin/icon_manager` → `Cpiconfiles::Claude::Cli` がエントリポイント。状態はすべてJSONファイル（`--data FILE`）に永続化される。

### 基本ワークフロー

```
scan（ディレクトリ走査）
  → snapshot（スキャン結果をスナップショットとして保存）
    → group list/sample（グループを確認・選択）
      → copy（選択グループのファイルをコピー、SHA256で検証）
```

### データモデル（永続化構造）

```
Storage（JSON）
├── ScanTargetDirectoryTable   # スキャン対象ディレクトリの登録一覧
├── snapshot_directories       # ScanTargetDirectory ID → SnapshotDirectory
│   └── SnapshotDirectory
│       ├── SnapshotTable      # IndividualSnapshot の履歴リスト
│       └── IndividualSnapshotDirectory（スナップショットごと）
│           ├── IconFileGroupTable   # (ディレクトリ, prefix) ごとのグループ
│           ├── IconFileTable        # ファイルパス・SHA256・幅・高さ
│           └── IconFileGroupItemTable  # グループ↔ファイルの中間テーブル
├── GlobalIconFileGroupTable   # ScanTargetDirectory ID → 最新スナップショットパス（高速参照用）
├── CopyMappingTable           # コピー済み記録（重複コピー防止に使用）
└── current_selection          # 現在選択中のグループID
```

### グルーピングロジック

`Scanner` が走査した結果を `Cli#group_scan_results` でグループ化する。グループキーは `[ディレクトリパス, prefix]`。prefix はファイル名から末尾のサイズ表記（`-16x16`、`_32x32` 等）を除去した文字列。同一prefixのファイルが1グループになる。

### GlobalIconFileGroupTable の役割

`snapshot_directories` を毎回全走査せず、各スキャンターゲットの「最新スナップショットパス」だけを保持するインデックス。`history build` サブコマンドで再構築可能。

### 画像メタデータ取得

- `.png`: バイナリヘッダのオフセット16バイト目から幅・高さを読み取る（外部ライブラリ不使用）
- `.svg`: REXML で `width`/`height` 属性、なければ `viewBox` から取得

### エラー階層

`Cpiconfiles::Claude::Error` を基底クラスとしてカテゴリ別にサブクラス化（`ScanError`, `GroupError`, `SnapshotError`, `CopyError`, `SamplingError`, `StorageError`）。CLI層で `Error` をキャッチして終了コード1を返す。

## コーディング規約

- RuboCop設定: TargetRubyVersion 3.2、文字列リテラルはダブルクォート強制
- すべてのファイルに `# frozen_string_literal: true` を付ける
- CI: Ruby 4.0.3 で `bundle exec rake`（spec + rubocop）を実行
- すべてのモデルクラスは `to_h` / `self.from_h` でシリアライズ対応する
