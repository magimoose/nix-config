{ pkgs, ... }:
{
  services = {
    gvfs.enable = true;
    blueman.enable = true; # for the Blueman applet (optional)
    gnome = {
      tinysparql.enable = true;
      #gnome-keyring.enable = true;
    };

    dbus.enable = true;
    fstrim.enable = true;

    # needed for GNOME services outside of GNOME Desktop
    dbus.packages = with pkgs; [
      gcr_3
      gnome-settings-daemon
    ];

    logind.settings.Login = {
      # don’t shutdown when power button is short-pressed
      HandlePowerKey = "ignore";
    };
  };
  virtualisation.docker = {
    enable = true;
    # Cap build cache so it can't fill the disk (was ~166GB).
    # defaultKeepStorage is deprecated: Docker maps it to reservedSpace (a floor, not a cap).
    daemon.settings.builder.gc = {
      enabled = true;
      defaultReservedSpace = "10GB"; # never prune below this
      defaultMaxUsedSpace = "30GB"; # prune down to this
      defaultMinFreeSpace = "40GB"; # also prune when the disk has less free than this
    };
    # Weekly: stopped containers, dangling images, and build cache unused for 7 days
    autoPrune = {
      enable = true;
      dates = "weekly";
      flags = [ "--filter" "until=168h" ];
    };
  };
}
