{ config, pkgs, shell, ... }:
let
  # The tab-name API other tools call (see scripts/zellij-tab-status.sh); they
  # look it up on PATH, so this module never names them.
  zellij-tab-status = pkgs.writeShellApplication {
    name = "zellij-tab-status";
    runtimeInputs = [ config.programs.zellij.package pkgs.jq pkgs.util-linux ];
    text = builtins.readFile ./scripts/zellij-tab-status.sh;
  };
in
{
  programs.zellij.enable = true;
  home.packages = [ zellij-tab-status ];

  programs.${shell} = {
    shellAliases = {
      zel = "zellij";
      zls = "zellij ls";
      zka = "zellij ka -y";
      zda = "zellij da -y";
      zsf = "zellij -l strider";
    };
    initContent = ''
      function __dotfiles_title_precmd() {
        local branch=$(git rev-parse --abbrev-ref HEAD 2>/dev/null)
        local host=$(hostname)
        local title="$host"
        if [[ -n "$branch" ]]; then
          title+="[$branch]"
        fi
        title+=":%~"
        print -Pn "\e]2;$title\a"
      }
      autoload -Uz add-zsh-hook
      add-zsh-hook precmd __dotfiles_title_precmd

      # The tab name only shows the directory, so redraw it when that changes
      # (and once at startup) rather than on every prompt. Redraw only: keeps
      # the icons other panes in this tab registered. Backgrounded so cd doesn't
      # wait on zellij IPC; the script locks the state file, so overlapping
      # redraws don't corrupt it.
      if [[ -n "$ZELLIJ" ]]; then
        function __dotfiles_tab_chpwd() { zellij-tab-status &>/dev/null &! }
        add-zsh-hook chpwd __dotfiles_tab_chpwd
        __dotfiles_tab_chpwd
      fi
    '';
  };
  home.file.".config/zellij/config.kdl".source = ./config.kdl;
  home.file.".config/zellij/layouts/compact.kdl".source = ./layouts/compact.kdl;
}
