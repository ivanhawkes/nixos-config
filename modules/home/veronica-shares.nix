{
  config,
  lib,
  osConfig,
  pkgs,
  ...
}:

{
  # Mount Veronica's SMB shares at login, using the password Nautilus saved in
  # the login keyring, so no credentials live in this repository.
  systemd.user.services = lib.genAttrs' [ "data" "ivan" ] (
    share:
    lib.nameValuePair "veronica-${share}" {
      Unit = {
        Description = "Mount smb://veronica/${share}";
        # Ordering after the target keeps an unreachable server from delaying login.
        After = [ "graphical-session.target" ];
        PartOf = [ "graphical-session.target" ];
        # Retry while the network comes up, then give up (e.g. laptop away from home).
        StartLimitIntervalSec = 300;
        StartLimitBurst = 5;
      };
      Service = {
        Environment = "GIO_EXTRA_MODULES=${osConfig.services.gvfs.package}/lib/gio/modules";
        ExecStart = "${lib.getExe' pkgs.glib "gio"} mount smb://veronica/${share}";
        Restart = "on-failure";
        RestartSec = 10;
        RuntimeMaxSec = 30;
      };
      Install.WantedBy = [ "graphical-session.target" ];
    }
  );

  # These dangle until their share is mounted.
  # shortcut: assumes uid 1000, change if the account's uid ever differs.
  home.file.data.source = config.lib.file.mkOutOfStoreSymlink "/run/user/1000/gvfs/smb-share:server=veronica,share=data";
  home.file.media.source = config.lib.file.mkOutOfStoreSymlink "/run/user/1000/gvfs/smb-share:server=veronica,share=data/media";
  home.file.shared.source = config.lib.file.mkOutOfStoreSymlink "/run/user/1000/gvfs/smb-share:server=veronica,share=ivan";
}
