{ config, pkgs, ... }: {
  imports = [
    ./hardware-configuration.nix
    ../../roles/common.nix
    ../../modules/nixos/uefi-boot.nix
    ../../roles/desktop.nix
    ../../roles/development.nix
    ../../roles/creative.nix
    ../../roles/fabrication.nix
    ../../roles/audio-production.nix
    ../../roles/video-production.nix
    ../../roles/gaming.nix
    ../../modules/nixos/network-browsing.nix
    ../../modules/nixos/development-network.nix
    ../../modules/nixos/brother-hl-l8260-cdw.nix
  ];
  home-manager.users.ivan.imports = [ ./home.nix ];
  networking.hostName = "lythir";
  nix.settings = {
    max-jobs = 2;
    cores = 12;
    substituters = [ "https://cache.nixos-cuda.org" ];
    trusted-public-keys = [ "cache.nixos-cuda.org:74DUi4Ye579gUqzH4ziL9IyiJBlDpMRn9MBN8oNan9M=" ];
  };

  systemd.services.nix-daemon.serviceConfig.OOMScoreAdjust = 500;
  zramSwap = {
    enable = true;
    memoryPercent = 50;
  };

  # Support the Windows drive.
  boot.supportedFilesystems = [ "ntfs" ];

  # Windows 11.
  fileSystems."/mnt/windows" = {
    device = "/dev/disk/by-uuid/80841A4F841A47D4";
    fsType = "ntfs3"; # or "ntfs-3g" if using ntfs3g
    options = [
      "nofail"
      "uid=1000"
      "gid=100"
    ];
  };

  # Projects and builds.
  fileSystems."/home/ivan/projects" = {
    device = "/dev/disk/by-uuid/53335c11-9b32-4859-bb70-d00482caf0a8";
    fsType = "ext4";
    options = [ "nofail" ];
  };

  # Lock the DRM device for Wayland compositors.
  environment.variables.WLR_DRM_DEVICES = "/dev/dri/by-path/pci-0000:0c:00.0-card";

  # 128 samples at 48 kHz, about 2.7 ms. JACK clients request it too, so another app's larger request cannot win.
  services.pipewire.extraConfig = {
    pipewire."10-low-latency"."context.properties"."default.clock.quantum" = 128;
    jack."10-low-latency"."jack.properties"."node.latency" = "128/48000";
  };

  # Enable LACT and its systemd daemon service
  services.lact.enable = true;

  # Tell Xserver/Wayland to use the nvidia driver alongside modesetting
  services.xserver.videoDrivers = [ "nvidia" ];

  hardware.nvidia = {
    # Modesetting is required for most modern WMs/DEs (Wayland and X11)
    modesetting.enable = true;

    powerManagement.enable = true;
    powerManagement.finegrained = false;

    # Set to false to use the fully proprietary kernel module instead of the open-source kernel module variant.
    # Note: RTX 40-series and 50-series support the open kernel modules (`open = true`),
    # but setting `open = false` strictly forces the completely proprietary kernel module.
    open = true;

    # Enable the nvidia-settings utility
    nvidiaSettings = true;

    # Select driver package (stable, latest, etc)
    package = config.boot.kernelPackages.nvidiaPackages.latest;
  };

  # Enable Bluetooth support.
  hardware.bluetooth = {
    enable = true;
    powerOnBoot = true;
    settings = {
      General = {
        Experimental = true;
      };
    };
    input = {
      General = {
        UserspaceHID = true;
      };
    };
  };

  programs.gpu-screen-recorder.enable = true;
  environment.systemPackages = [ pkgs.lact ];
  # Installation compatibility baseline; do not bump on upgrades.
  system.stateVersion = "26.05";
}
