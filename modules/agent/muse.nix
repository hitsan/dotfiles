{ pkgs, ... }:
{
  home.packages = [ pkgs.muse-code ];

  # サブスクリプションでは、既定でプロンプトやコードが学習に使われうる
  home.sessionVariables.MUSE_CONTRIBUTOR_MODE = "0";
}
