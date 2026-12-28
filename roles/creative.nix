{ pkgs, ... }:
let
  # KiCad's OpenCASCADE 7.6 segfaults on some STEP models (e.g. SW_SPST_TL3342) when built
  # with GCC 16, which crashes the 3D viewer and STEP export. Load a GCC 15 build of it
  # instead; done in the wrapper so KiCad itself still comes from the binary cache.
  # shortcut: pins a compiler, remove once nixpkgs' own build opens that model.
  occt = pkgs.opencascade-occt_7_6.override { stdenv = pkgs.gcc15Stdenv; };
  kicad = pkgs.kicad.overrideAttrs (old: {
    makeWrapperArgs = old.makeWrapperArgs ++ [ "--prefix LD_LIBRARY_PATH : ${occt}/lib" ];
  });
in
{
  imports = [ ../modules/nixos/blender.nix ];
  environment.systemPackages = with pkgs; [
    krita
    inkscape
    freecad
    kicad
  ];

  # World Machine ships only as an AppImage, which expects these libraries from the host.
  # binfmt runs any AppImage directly through this wrapper.
  programs.appimage = {
    enable = true;
    binfmt = true;
    package = pkgs.appimage-run.override {
      extraPkgs = pkgs: [
        pkgs.readline
        pkgs.zstd
        pkgs.libxcb-cursor
      ];
    };
  };
}
