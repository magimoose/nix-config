{ ... }:
{
  services.hypridle = {
    enable = true;

    settings = {
      general = {
        # avoid starting a second hyprlock if already locked
        lock_cmd = "pidof hyprlock || hyprlock";
      };

      listener = [
        {
          timeout = 600; # 10 min
          on-timeout = "loginctl lock-session";
        }
      ];
    };
  };
}
