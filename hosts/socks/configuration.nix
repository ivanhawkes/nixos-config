{ pkgs, ... }: {
  imports = [
    ./hardware-configuration.nix
    ../../roles/common.nix
    ../../modules/nixos/uefi-boot.nix
    ../../roles/desktop.nix
    ../../roles/development.nix
    ../../roles/creative.nix
    ../../roles/audio-production.nix
    ../../roles/video-production.nix
    ../../modules/nixos/network-browsing.nix
    ../../modules/nixos/brother-hl-l8260-cdw.nix
  ];
  networking.hostName = "socks";
  # Noctalia's screen recorder plugin needs both; slurp picks capture regions.
  programs.gpu-screen-recorder.enable = true;
  environment.systemPackages = [ pkgs.slurp ];
  # VA-API driver for the Intel iGPU; without it there is no hardware video encoding.
  hardware.graphics.extraPackages = [ pkgs.intel-media-driver ];
  # Keep laptop power controls independently of the removed GNOME session.
  services.power-profiles-daemon.enable = true;
  # The BIOS, not the OS, times out the keyboard backlight (15 s by default,
  # on AC too). Keep it lit; write only on a change to spare the BIOS store.
  systemd.services.keyboard-backlight = {
    description = "Keep the HP keyboard backlight on";
    wantedBy = [ "multi-user.target" ];
    serviceConfig.Type = "oneshot";
    script = ''
      ${pkgs.kmod}/bin/modprobe hp_bioscfg
      attributes=/sys/class/firmware-attributes/hp-bioscfg/attributes
      set_attribute() {
        if [ "$(cat "$attributes/$1/current_value")" != "$2" ]; then
          printf '%s' "$2" > "$attributes/$1/current_value"
        fi
      }
      set_attribute "Backlit keyboard timeout" "Never."
      set_attribute "Automatic Keyboard Backlit" "Disable"
    '';
  };
  hardware.enableRedistributableFirmware = true;
  hardware.wirelessRegulatoryDatabase = true;
  boot.extraModprobeConfig = ''
    options cfg80211 ieee80211_regdom="AU"
  '';
  # Installation compatibility baseline; do not bump on upgrades.
  system.stateVersion = "26.05";
}
