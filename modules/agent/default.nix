{ lib, ... }:
{
  imports = [
    ./claude
    ./codex.nix
    ./muse.nix
  ];

  nixpkgs.config.allowUnfreePredicate = pkg:
    builtins.elem (lib.getName pkg) [
      "claude-code"
      "muse-code"
    ];
}
