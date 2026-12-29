# dotfiles

Nix Flakes + Home Manager で管理する dotfiles（x86_64-linux / WSL2）。

## セットアップ

前提: Nix（flakes 有効化済み）

```sh
git clone git@github.com:hitsan/dotfiles.git
cd dotfiles
home-manager switch --flake .
```

## 主要コマンド

```sh
# 設定を適用
home-manager switch --flake .

# ビルドのみ（適用しない）
home-manager build --flake .

# flake の更新
nix flake update
```
