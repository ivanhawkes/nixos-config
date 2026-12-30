{ pkgs, ... }: {
  environment.systemPackages = with pkgs; [
    samba
    cifs-utils
  ];
  # Keep the default package: plain pkgs.gvfs cannot save passwords to the keyring.
  services.gvfs.enable = true;
  # NetBIOS discovery only; file sharing and winbind remain disabled.
  services.samba = {
    enable = true;
    smbd.enable = false;
    winbindd.enable = false;
  };
  networking.firewall.allowedUDPPorts = [
    137
    138
  ];
}
