# dotfiles

Nix Flakes + Home Manager で管理する dotfiles（x86_64-linux / WSL2）。

## 主要コマンド

```sh
# 設定を適用
home-manager switch --flake .

# ビルドのみ（適用しない）
home-manager build --flake .

# flake の更新
nix flake update
```

## アーキテクチャ

### inputs
| input | 用途 |
|-------|------|
| `nixpkgs-unstable` | パッケージ |
| `home-manager` | ユーザー設定管理 |

### extraSpecialArgs（全モジュールで利用可能）
| 変数 | 値 |
|------|-----|
| `user` | `hitsan` |
| `email` | GitHub noreply アドレス |
| `home` | `/home/hitsan` |
| `shell` | `zsh` |

### モジュール構成
```
home/default.nix   # ユーザー設定（username, stateVersion, EDITOR, ssh）
modules/default.nix  # 全モジュールを import するだけの集約ファイル
modules/<name>/    # 各ツールの設定（下記参照）
```

## モジュール一覧

| ディレクトリ | 内容 |
|-------------|------|
| `shell/` | zsh, zoxide, fzf, pay-respects（シェル本体と、シェル操作そのものを拡張するツール） |
| `dev/` | just, gnumake, devbox, direnv, act, mutagen |
| `cli/` | bat, eza, fd, ripgrep, jq, glow, termscp, vhs, navi（他ツールと連携しない単体コマンド） |
| `lang/` | プログラミング言語ランタイム |
| `editor/` | neovim |
| `terminal/` | zellij |
| `git/` | git, gh, glab, ghq, lazygit, worktrunk |
| `agent/` | claude, codex |
| `container/` | lazydocker |
| `files/` | yazi, fonts（CJK日本語フォント） |
| `browser/` | chromium |

## 新モジュールを追加するとき

1. `modules/<name>/default.nix` を作成（非nixアセットを同梱するなら `foo/` ディレクトリ、純nixなら `foo.nix` フラットファイル）
2. `modules/default.nix` の `imports` に `./name` を追加
3. モジュール引数に必要な `extraSpecialArgs` 変数を宣言する

```nix
# modules/<name>/default.nix のテンプレート
{ pkgs, shell, ... }:
{
  home.packages = with pkgs; [ ... ];
  programs.${shell}.shellAliases = { ... };
}
```

## Git ワークフロー

- 実装作業で `main` を直接編集しない。作業用の branch を切ってから編集する
  （`git checkout -b feature/<topic>`）。
- 複数セッションで並列に作業する場合は branch だけでなく
  `git worktree add ../dotfiles-<topic> -b feature/<topic>` で作業ディレクトリ
  も分離する。理由: 同じ作業ディレクトリを共有すると、別セッションの
  未コミット変更やコミットタイミングと衝突するため。
- 作業完了後は PR 経由でマージし、worktree を使った場合は
  `git worktree remove` とローカル branch 削除で片付けてから `main` を
  最新化する。

## 注意点

- `home.stateVersion` は変更しない（Home Manager の互換性に影響）
- パッケージ追加は `home.packages` より `programs.<name>.enable` を優先する
- `shell` 変数を使って `programs.${shell}` に設定を書くとシェル非依存になる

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
