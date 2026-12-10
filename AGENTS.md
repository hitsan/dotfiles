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
- それ以外のモジュール同士の連携は、提供する側のモジュールがツール名を含まない
  コマンド（API）を PATH に置き、使う側はそれを呼ぶだけにする。提供する側は
  使う側を知らない。使う側は API が無ければ何もしない。
  例: zellij モジュールが `zellij-tab-status` を提供し、Claude の zellij-status mod
  がそれを呼んで tab 名にアイコンを出す。
- 使う側を読み込むかどうかを相手の有無で切り替える必要がある間だけ、使う側の
  モジュールで `lib.mkIf config.programs.<依存先>.enable` を使う
  （例: `agent/claude/` の `CLAUDE_CODE_PLUGIN_DIRS`。plugin に移せば不要になる）。

## Review guidelines

- レビューコメントは日本語で書く。
