# Claude Code エージェントオーケストレーションシステム

[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](https://opensource.org/licenses/MIT)
[![Claude Code](https://img.shields.io/badge/Claude-Code-blueviolet)](https://claude.ai/code)
[![Version](https://img.shields.io/badge/version-4.2.0-blue)](#)
[![GitHub stars](https://img.shields.io/github/stars/masanao-ohba/claude-manifests?style=social)](https://github.com/masanao-ohba/claude-manifests/stargazers)
[![GitHub forks](https://img.shields.io/github/forks/masanao-ohba/claude-manifests?style=social)](https://github.com/masanao-ohba/claude-manifests/network/members)
[![GitHub issues](https://img.shields.io/github/issues/masanao-ohba/claude-manifests)](https://github.com/masanao-ohba/claude-manifests/issues)
[![GitHub pull requests](https://img.shields.io/github/issues-pr/masanao-ohba/claude-manifests)](https://github.com/masanao-ohba/claude-manifests/pulls)
[![Maintained](https://img.shields.io/badge/Maintained%3F-yes-green.svg)](#)
[![macOS](https://img.shields.io/badge/macOS-compatible-brightgreen)](#)
[![PRs Welcome](https://img.shields.io/badge/PRs-welcome-brightgreen.svg)](https://github.com/masanao-ohba/claude-manifests/pulls)
[![Made with Claude](https://img.shields.io/badge/Made%20with-Claude-orange)](https://claude.ai)

Claude Code向けのマルチエージェントオーケストレーションシステムです。スキル駆動型アーキテクチャにより、複数のプロジェクトや技術スタックにわたって一貫性のある再利用可能なAI支援開発を実現します。

## このシステムを使う理由

Claude Codeで複雑なプロジェクトを扱う際、以下のような課題に直面することがあります：

| 課題 | このシステムなし | このシステムあり |
|------|-----------------|-----------------|
| **品質のばらつき** | AIがテストやレビューをスキップすることがある | 完了前に品質ゲートを強制 |
| **繰り返しの説明** | 毎セッションでプロジェクトルールを再説明 | 設定からルールを自動読み込み |
| **複雑なタスク処理** | 大きなタスクを手動で分解 | 専門エージェントへ自動ルーティング |
| **技術スタックの切替** | スタックごとに異なるプロンプト | スキルがエージェントをあらゆる技術に適応 |

## 目次

- [クイックスタート](#クイックスタート)
- [主な特徴](#主な特徴)
- [インストール](#インストール)
- [使い方](#使い方)
- [設定](#設定)
- [アーキテクチャ概要](#アーキテクチャ概要)
- [リファレンス](#リファレンス)
- [ライセンス](#ライセンス)

## クイックスタート

```bash
# 1. ~/.claude/ にクローン
git clone https://github.com/your-repo/claude-orchestration.git ~/.claude

# 2. プロジェクト固有のコンテキスト用にCLAUDE.mdを作成
# ビジネスルール、制約、テストコマンド、アーキテクチャの決定事項を追加

# 3. Claude Codeを起動
cd /path/to/your/project
claude
```

これだけです！完全なオーケストレーションシステムが必要な場合は `/dev-workflow` を使用します。

## 主な特徴

| 機能 | 説明 |
|------|------|
| **オンデマンドワークフロー** | `/dev-workflow` コマンドで起動 - 常時有効ではない |
| **チームオーケストレーション** | TeamCreateベースの並列実行とタスク依存関係 |
| **スキルベースの適応** | 同じエージェントがPHP、TypeScript、Reactなど様々な技術にスキル経由で対応 |
| **品質ゲート** | `type: agent` フックが実際のコードベースに対して成果物を検証 |
| **受入基準ブリッジ** | GCがエージェントメモリに基準を永続化、DEフックがドリフトを検証 |
| **設定としてのプロジェクトルール** | CLAUDE.mdで制約を定義し、自動的に強制 |
| **マルチプロジェクト対応** | 1つのシステムで、異なる技術スタックの複数プロジェクトに対応 |

## インストール

### 前提条件

- [Claude Code](https://docs.anthropic.com/en/docs/claude-code) - AnthropicのCLIツール

### セットアップ

```bash
# このリポジトリを ~/.claude/ にクローン
git clone https://github.com/your-repo/claude-orchestration.git ~/.claude

# インストールを確認
ls ~/.claude/agents/    # エージェント定義が表示されるはず
ls ~/.claude/skills/    # スキル定義が表示されるはず

# プロジェクトにオーケストレーションフックを注入
~/.claude/scripts/inject-settings.sh /path/to/your/project
```

## 使い方

### 1. プロジェクトを設定

プロジェクトルートに **`CLAUDE.md`** を作成します：
- ビジネスルールと制約
- テストコマンドと実行手順
- アーキテクチャの決定事項
- 説明付きの禁止パターン

### 2. Claude Codeを起動

```bash
cd /path/to/project
claude
```

デフォルトでは、Claude Codeは直接実行モードで動作します。複雑なタスクには：

```
/dev-workflow
JWT認証でユーザー認証機能を実装してください。

要件:
- ログイン/ログアウトエンドポイント
- トークンリフレッシュ機能
- セッション管理
```

`/dev-workflow` コマンドは：
1. 要件を分析し受入基準を定義
2. タスクスケールを評価し、必要に応じて分解
3. タスク依存関係のあるチームを作成して実行
4. 完了前に品質ゲートを強制

## 設定

プロジェクト固有の設定は、プロジェクトの `CLAUDE.md` に記述します。Claude Codeが起動時にネイティブに読み込みます。

### CLAUDE.mdに記述する内容

| 情報 | 例 |
|------|-----|
| アーキテクチャ制約 | 「Controllerにビジネスロジックを含めてはならない」 |
| テストルール | テストコマンド、禁止パターン |
| コーディング規約 | フレームワーク固有の規約 |
| Gitポリシー | コミット形式、プッシュポリシー |

### CLAUDE.md の例

```markdown
## アーキテクチャ
- Controllerにビジネスロジックを含めてはならない - ServiceまたはModelに委譲する
- Model間の循環依存は禁止

## テスト
- テストコマンド: `docker compose run --rm web vendor/bin/phpunit`
- 本番コードをモックしてはならない。外部依存のみモック可

## Git
- conventional commit形式を使用
- 明示的なリクエストなしにpushしない
```

エージェントとスキルの紐付けは、エージェント定義ファイルのfrontmatter（`skills:` フィールド）で宣言します。

### オーケストレーションフックの注入

提供されたスクリプトでプロジェクトにフックを追加・マージできます：

```bash
# .claude/settings.json がなければ作成、あればマージ
~/.claude/scripts/inject-settings.sh /path/to/your/project
```

`SubagentStart`（セッションスコープの受入基準永続化）と `SubagentStop`（`type: agent` フックによるコードベース検証）がプロジェクトに注入されます。

## アーキテクチャ概要

オーケストレーションシステムは `/dev-workflow` コマンドで起動します。メインエージェントがコマンドの指示に従い、以下のワークフローを調整します。

```mermaid
flowchart TD
    subgraph Analysis["🔍 分析フェーズ"]
        A[ユーザーリクエスト] --> B["/dev-workflow"]
        B --> G[goal-clarifier]
        G --> H{要件の<br/>明確化が必要?}
        H -->|Yes| I[AskUserQuestion]
        I --> G
        H -->|No| J[task-scale-evaluator]
    end

    subgraph Execution["⚙️ 実行フェーズ"]
        J -->|trivial| D[直接Task<br/>code-developer]
        J -->|non-trivial| TR[task-router]
        TR --> TC[TeamCreate]
        TC --> TK[TaskCreate with deps]
        TK --> DYN["動的チームメイト<br/>(task-routerの割当に基づく)"]
        DYN --> O{テスト成功?}
        O -->|No| P[test-failure-debugger]
        P --> DYN
    end

    subgraph Evaluation["✅ 評価フェーズ"]
        O -->|Yes| R[deliverable-evaluator]
        DYN --> R
        R --> S{基準を<br/>満たす?}
        S -->|No| FIX[修正タスク作成]
        FIX --> DYN
    end

    subgraph Cleanup["📋 クリーンアップ"]
        S -->|Yes| TD[TeamDelete]
        D --> U[完了]
        TD --> U
    end

    style Analysis fill:#fff8e1,stroke:#f9a825
    style Execution fill:#e8f5e9,stroke:#388e3c
    style Evaluation fill:#fce4ec,stroke:#c2185b
    style Cleanup fill:#f3e5f5,stroke:#7b1fa2
```

**データフロー**: `task`オブジェクト（`acceptance_criteria`、サブタスクごとの`agent`と`skills`を含む）がGC → TSE → task-router → TeamCreateタスク → DEへ渡されます。

### 動作の仕組み

`/dev-workflow` を実行すると：

1. **分析**: `goal-clarifier`が`acceptance_criteria`を含む`task`を定義し、`task-scale-evaluator`がスケールを分類してサブタスクに分解
2. **実行**: 非自明なタスクの場合、`task-router`がサブタスクごとにエージェントとスキルを割り当て、大規模並列ワークロード向けのマルチインスタンスチームメイトを含むチームメイト配置を計画。その後`TeamCreate`でチームを作成し、ルーティング計画に基づいてチームメイトをスポーン
3. **品質**: `quality-reviewer`がコードを確認、`deliverable-evaluator`が`acceptance_criteria`を検証
4. **クリーンアップ**: PASSの場合はチームメイトをシャットダウンしチームを削除。FAILの場合は修正タスクを作成してサイクルを繰り返し

**単純なタスク**はチーム作成をスキップし、直接`Task(code-developer)`で委譲します。

**`/dev-workflow`なしの場合**: Claude Codeは直接実行モードで動作し、すべてのツールにアクセスできます。

### 主要エージェント

| エージェント | 役割 |
|-------------|------|
| quick-classifier | リクエストが単純か複雑かを判定 |
| goal-clarifier | `acceptance_criteria`を含む`task`オブジェクトを定義し、エージェントメモリに永続化 |
| code-developer | ロードされたスキルに従ってコードを記述（worktreeで分離実行） |
| test-executor | テストを実行し結果を報告 |
| quality-reviewer | コード品質とセキュリティをレビュー |
| deliverable-evaluator | `acceptance_criteria`に対して評価。`type: agent` フックがGCの元基準と突合検証 |

## リファレンス

<details>
<summary><strong>エージェント一覧（13エージェント）</strong></summary>

| Agent | 責務 | アクション |
|-------|------|----------|
| quick-classifier | リクエスト分類 | 直接実行可否の判定 |
| goal-clarifier | 要件分析 | 達成条件の定義 |
| task-scale-evaluator | 複雑性評価 | スケール分類・分解 |
| task-router | エージェントルーティング | エージェント/スキル割当、チームメイト配置計画 |
| design-architect | アーキテクチャ設計 | 技術設計とパターン選定 |
| code-developer | コード実装 | スキルに従ったコード記述 |
| test-developer | テスト実装 | テストコードの記述 |
| test-strategist | テスト計画 | テスト方針とケース設計 |
| test-executor | テスト実行 | テスト実行と合否判定 |
| test-failure-debugger | 失敗分析 | 原因調査と修正提案 |
| quality-reviewer | 品質レビュー | コード品質とセキュリティ確認 |
| deliverable-evaluator | 受入検証 | 達成条件との照合 |
| doc-updater | ドキュメント | ドキュメント更新 |

</details>

<details>
<summary><strong>スキル一覧（43スキル）</strong></summary>

### 汎用スキル (17)

| Skill | 説明 |
|-------|------|
| acceptance-criteria | 受入基準パターン |
| code-reviewer | 汎用コードレビューパターン |
| completion-evaluator | タスク完了検証 |
| delegation-router | エージェント委譲パターン |
| deliverable-validator | 成果物検証ルール |
| design-patterns | SOLID、DRY、KISSパターン |
| evaluation-criteria | 最終評価基準 |
| failure-analysis | テスト失敗分類と原因分析パターン |
| git-operator | Git操作パターン |
| requirement-analyzer | 要件分析パターン |
| task-scaler | タスク複雑性評価 |
| test-execution | テスト実行戦略と結果レポート |
| test-patterns | テストコード実装パターン |
| sequential-test-execution | 逐次テスト実行戦略 |
| csv-handler | CSVファイル読み書き操作 |
| workflow-patterns | ワークフロー調整パターン |

### PHP スキル (3)

| Skill | 説明 |
|-------|------|
| coding-standards | PSR-12とPHPベストプラクティス |
| security-patterns | OWASP、入力検証 |
| testing-standards | PHPUnitベストプラクティス |

### PHP-CakePHP スキル (12)

| Skill | 説明 |
|-------|------|
| code-implementer | CakePHP MVCパターン |
| code-reviewer | CakePHPコードレビュー |
| database-designer | データベーススキーマ設計 |
| fixture-generator | テストフィクスチャ生成 |
| functional-designer | 機能仕様設計 |
| migration-checker | マイグレーション検証 |
| multi-tenant-db-handler | マルチテナントパターン |
| refactoring-advisor | リファクタリング推奨 |
| requirement-analyzer | CakePHP要件分析 |
| test-case-designer | テストケース設計 |
| test-validator | テスト品質検証 |
| controller-early-return | コントローラー早期リターンパターン |

### TypeScript スキル (10)

| Skill | 説明 |
|-------|------|
| typescript/coding-standards | TypeScriptベストプラクティス |
| typescript-react/* | Reactパターン（5スキル） |
| typescript-nextjs/* | Next.jsパターン（3スキル） |
| typescript-react-query/patterns | TanStack Queryパターン |
| typescript-zustand/patterns | Zustand状態管理パターン |
| typescript-react/structural-integrity | React構造整合性パターン |

</details>

<details>
<summary><strong>フック使用マトリクス（上級者向け）</strong></summary>

### settings.json フック（プロジェクトレベル）

| イベント | フック型 | 用途 |
|---------|---------|------|
| SubagentStart (goal-clarifier) | `type: command` | 受入基準永続化用のsession_id注入 |
| SubagentStop (goal-clarifier) | `type: agent` | コードベースに対する基準品質検証 |
| SubagentStop (task-scale-evaluator) | `type: agent` | スケール分析精度の検証 |
| SubagentStop (code-developer) | `type: agent` | コードベースに対する実装検証 |
| SubagentStop (test-executor) | `type: agent` | 実テスト出力に対する結果検証 |
| SubagentStop (quality-reviewer) | `type: agent` | 実コードに対するレビュー所見の検証 |
| SubagentStop (deliverable-evaluator) | `type: agent` | GCの元基準に対する判定結果の突合検証 |

### エージェントStopフック（frontmatter）

| Agent | Stop Hook |
|-------|:---------:|
| goal-clarifier | ✅️ |
| task-scale-evaluator | ✅️ |
| code-developer | ✅️ |
| test-executor | ✅️ |
| quality-reviewer | ✅️ |
| deliverable-evaluator | ✅️ |

### スキルフック

| Skill | PostToolUse | 用途 |
|-------|:-----------:|------|
| php/coding-standards | ✅️ | PHP構文チェック (`php -l`) |
| typescript/coding-standards | ✅️ | ESLintチェック |

**アーキテクチャ原則:**
- **`type: agent` フック**: 検証用サブエージェントを生成し、Read/Grep/Glob/Bashで実際のコードベース状態を検査
- **スキル**: パターンと規約を提供。プロジェクト固有ルールはCLAUDE.mdから取得
- **GC-DEブリッジ**: SubagentStartがsession_idを注入 → GCが基準を永続化 → DEフックが読み取り・突合検証

</details>

<details>
<summary><strong>スキル使用マトリクス（上級者向け）</strong></summary>

| Agent | 使用スキル |
|-------|-----------|
| goal-clarifier | requirement-analyzer, acceptance-criteria |
| task-scale-evaluator | task-scaler |
| task-router | delegation-router |
| design-architect | design-patterns |
| code-developer | design-patterns |
| test-developer | test-patterns |
| test-executor | test-execution |
| test-failure-debugger | failure-analysis |
| quality-reviewer | code-reviewer |
| deliverable-evaluator | completion-evaluator, evaluation-criteria, deliverable-validator |

言語/フレームワーク固有スキル（例: `php-cakephp/*`）はエージェント定義ファイルのfrontmatter（`skills:` フィールド）で紐付けます。

</details>

## ライセンス

MIT License - 詳細は[LICENSE](LICENSE)ファイルを参照してください。

---

**バージョン**: 4.2.0
**最終更新日**: 2026-03-18
