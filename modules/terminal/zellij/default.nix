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

        # Redraw only: keeps the icons other panes in this tab registered.
        if [[ -n "$ZELLIJ" ]]; then
          zellij-tab-status
        fi
      }
      autoload -Uz add-zsh-hook
      add-zsh-hook precmd __dotfiles_title_precmd
    '';
  };
  home.file.".config/zellij/config.kdl".source = ./config.kdl;
  home.file.".config/zellij/layouts/compact.kdl".source = ./layouts/compact.kdl;
}
