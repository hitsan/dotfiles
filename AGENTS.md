# dotfiles

Nix Flakes + Home Manager で管理

## モジュールの置き場所

- `shell/`: シェル本体と、シェル操作そのものを拡張するツール
- `cli/`: 他ツールと連携しない単体コマンド
- 非nixアセットを同梱するなら `foo/` ディレクトリ、純nixなら `foo.nix` フラットファイルにする。

## 注意点

- `home.stateVersion` は変更しない（Home Manager の互換性に影響）
- パッケージ追加は `home.packages` より `programs.<name>.enable` を優先する
- シェル設定は `programs.${shell}` に書く（シェル非依存にするため）

## モジュール間の依存

- shell は全モジュールの土台。どのモジュールも `programs.${shell}` に alias や
  init を無条件に書いてよい（`shell/` に集約しない）。
- それ以外のモジュール同士の連携設定は、使う側のモジュールに置き、
  `lib.mkIf config.programs.<依存先>.enable` で囲む。
  例: zellij-status mod の `CLAUDE_CODE_PLUGIN_DIRS` は `agent/claude/` に置き、
  `config.programs.zellij.enable` で条件付けしている。

## Review guidelines

- レビューコメントは日本語で書く。
