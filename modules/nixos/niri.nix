{ inputs, pkgs, ... }:

{
  # Enable the system-level Niri package and polkit integration.
  programs.niri = {
    enable = true;
    package = pkgs.niri;
  };

  # Ensure a Wayland-compatible display manager session exists.
  services.displayManager.gdm.enable = true;

  # Noctalia lock screen / shell, spawned by the niri config.
  environment.systemPackages = [
    inputs.noctalia.packages.${pkgs.stdenv.hostPlatform.system}.default

    # Niri integrates with xwayland-satellite automatically: it creates the
    # X11 socket, exports $DISPLAY, and spawns xwayland-satellite on demand
    # when an X11 client connects (restarting it if it dies).
    # Patched to round popup sizes up at fractional scale: rounding down left GTK
    # menus 1px short, so they switched to scroll mode (Bambu Studio, KiCad).
    # shortcut: local patch on 0.8.3, drop once upstream fixes popup rounding (issue #287).
    (pkgs.xwayland-satellite.overrideAttrs (old: {
      patches = (old.patches or [ ]) ++ [ ./xwayland-satellite-popup-round.patch ];
    }))
  ];

  # Use Niri's GNOME screencast backend and GTK for ordinary app dialogs.
  xdg.portal = {
    enable = true;
    extraPortals = [
      pkgs.xdg-desktop-portal-gnome
      pkgs.xdg-desktop-portal-gtk
    ];
    config.common.default = [
      "gnome"
      "gtk"
    ];
  };
}
