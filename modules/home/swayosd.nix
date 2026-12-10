{ lib, pkgs, ... }:
let
  inherit (lib.generators) mkLuaInline;

  mainMod = "SUPER";

  # A Lua string literal. JSON string escaping is valid Lua escaping here.
  str = builtins.toJSON;

  # One `hl.bind(keys, dispatcher, opts)` call. `opts` selects when the bind
  # is active: `locked` also on the lock screen, `repeating` while held,
  # `release` on key release.
  bind = keys: cmd: opts: {
    _args = [
      keys
      (mkLuaInline "hl.dsp.exec_cmd(${str cmd})")
      opts
    ];
  };
in
{
  home.packages = with pkgs; [ swayosd ];

  wayland.windowManager.hyprland = {
    settings = {
      on = [
        {
          _args = [
            "hyprland.start"
            (mkLuaInline ''
              function()
                hl.exec_cmd("swayosd-server")
              end'')
          ];
        }
      ];

      bind = [
        (bind "XF86AudioMute" "swayosd-client --output-volume mute-toggle" { })

        # binds active in lockscreen
        (bind "XF86MonBrightnessUp" "swayosd-client --brightness raise 5%+" {
          locked = true;
        })
        (bind "XF86MonBrightnessDown" "swayosd-client --brightness lower 5%-" {
          locked = true;
        })
        (bind "${mainMod} + XF86MonBrightnessUp" "brightnessctl set 100%" {
          locked = true;
        })
        (bind "${mainMod} + XF86MonBrightnessDown" "brightnessctl set 0%" {
          locked = true;
        })

        # binds that repeat when held
        (bind "XF86AudioRaiseVolume"
          "swayosd-client --output-volume +2 --max-volume=100"
          {
            locked = true;
            repeating = true;
          }
        )
        (bind "XF86AudioLowerVolume" "swayosd-client --output-volume -2" {
          locked = true;
          repeating = true;
        })
        (bind "${mainMod} + f11" "swayosd-client --output-volume +2 --max-volume=100" {
          locked = true;
          repeating = true;
        })
        (bind "${mainMod} + f12" "swayosd-client --output-volume -2" {
          locked = true;
          repeating = true;
        })

        # binds that fire on key release
        (bind "CAPS + Caps_Lock" "swayosd-client --caps-lock" { release = true; })
        (bind "Scroll_Lock" "swayosd-client --scroll-lock" { release = true; })
        (bind "Num_Lock" "swayosd-client --num-lock" { release = true; })
      ];
    };
  };

  xdg.configFile."swayosd/style.css".text = ''
    window {
        padding: 0px 10px;
        border-radius: 25px;
        border: 10px;
        background: alpha(#282828, 0.99);
    }

    #container {
        margin: 15px;
    }

    image, label {
        color: #FBF1C7;
    }

    progressbar:disabled,
    image:disabled {
        opacity: 0.95;
    }

    progressbar {
        min-height: 6px;
        border-radius: 999px;
        background: transparent;
        border: none;
    }
    trough {
        min-height: inherit;
        border-radius: inherit;
        border: none;
        background: alpha(#DDDDDD, 0.2);
    }
    progress {
        min-height: inherit;
        border-radius: inherit;
        border: none;
        background: #FBF1C7;
    }
  '';
}
