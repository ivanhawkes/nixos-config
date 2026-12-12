{
  config,
  lib,
  pkgs,
  ...
}:

{
  imports = [
    ../modules/nixos/steam.nix
  ];

  environment.systemPackages = [ pkgs.jstest-gtk ];
}
