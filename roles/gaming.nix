{
  config,
  lib,
  pkgs,
  ...
}:

{
  imports = [
    ../modules/nixos/steam.nix
    ../modules/nixos/dualsense-idle.nix
  ];

  environment.systemPackages = [ pkgs.jstest-gtk ];
}
