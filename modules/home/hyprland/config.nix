{ lib, ... }:
let
  inherit (lib.generators) mkLuaInline;

  browser = "firefox";
  terminal = "kitty";
  laptopMonitor = "eDP-1";
  externalMonitor = "DP-2";

  mainMod = "SUPER";

  # A Lua string literal. JSON string escaping is valid Lua escaping here.
  str = builtins.toJSON;

  # One `hl.bind(keys, dispatcher)` call. `dispatcher` is raw Lua text, so it
  # goes through mkLuaInline instead of being quoted as a string.
  bind = keys: dispatcher: {
    _args = [
      keys
      (mkLuaInline dispatcher)
    ];
  };

  # Dispatchers used by more than one bind.
  exec = cmd: "hl.dsp.exec_cmd(${str cmd})";
  execRule = cmd: rule: "hl.dsp.exec_cmd(${str cmd}, ${rule})";
  focusWorkspace = ws: "hl.dsp.focus({ workspace = ${str ws} })";

  # Every direction is bound on both the arrow key and the vim key.
  # `dx` and `dy` are the pixel steps for resize and move.
  directions = [
    {
      keys = [
        "left"
        "h"
      ];
      dir = "left";
      dx = -80;
      dy = 0;
    }
    {
      keys = [
        "right"
        "l"
      ];
      dir = "right";
      dx = 80;
      dy = 0;
    }
    {
      keys = [
        "up"
        "k"
      ];
      dir = "up";
      dx = 0;
      dy = -80;
    }
    {
      keys = [
        "down"
        "j"
      ];
      dir = "down";
      dx = 0;
      dy = 80;
    }
  ];

  # Bind one dispatcher on every direction key, under the given modifiers.
  directionBinds =
    mods: dispatcher:
    lib.concatMap (
      d: map (key: bind "${mods} + ${key}" (dispatcher d)) d.keys
    ) directions;

  # Workspace 1 to 10 on the dvorak-programmer number row.
  workspaceKeys = [
    "ampersand"
    "bracketleft"
    "braceleft"
    "braceright"
    "parenleft"
    "equal"
    "asterisk"
    "parenright"
    "plus"
    "bracketright"
  ];

  workspaceBinds = lib.imap1 (
    index: key: bind "${mainMod} + ${key}" (focusWorkspace (toString index))
  ) workspaceKeys;

  # The same keys with SHIFT move the window without following it.
  moveToWorkspaceBinds = lib.imap1 (
    index: key:
    bind "${mainMod} + SHIFT + ${key}" "hl.dsp.window.move({ workspace = ${toString index}, follow = false })"
  ) workspaceKeys;

  # Commands to run once, when Hyprland starts. Each entry is the Lua text of
  # one statement inside the `hyprland.start` handler.
  startup = [
    "hl.exec_cmd(${str "dbus-update-activation-environment --all --systemd WAYLAND_DISPLAY XDG_CURRENT_DESKTOP"})"
    "hl.exec_cmd(${str "systemctl --user import-environment WAYLAND_DISPLAY XDG_CURRENT_DESKTOP"})"

    "hl.exec_cmd(${str "nm-applet &"})"
    "hl.exec_cmd(${str "poweralertd &"})"
    "hl.exec_cmd(${str "wl-clip-persist --clipboard both &"})"
    "hl.exec_cmd(${str "wl-paste --watch cliphist store &"})"
    # waybar is toggled with mainMod SHIFT + B
    "hl.exec_cmd(${str "swaync &"})"
    "hl.exec_cmd(${str "vicinae server &"})"
    "hl.exec_cmd(${str "hyprctl setcursor Bibata-Modern-Ice 24 &"})"
    "hl.exec_cmd(${str "swww-daemon &"})"
    "hl.exec_cmd(${str "power-mode auto &"})"

    "hl.exec_cmd(${str "hyprlock"})"

    "hl.exec_cmd(${str "track-editor-dir &"})"
    "hl.exec_cmd(${str "claude-linear-watch &"})"
    "hl.exec_cmd(${str "handle-monitor-connect &"})"

    ''hl.exec_cmd(${str browser}, { workspace = "1 silent" })''
    ''hl.exec_cmd(${str terminal}, { workspace = "2 silent" })''
  ];

  startupBody = lib.concatMapStringsSep "\n" (
    statement: "  " + statement
  ) startup;
in
{
  wayland.windowManager.hyprland = {
    settings = {
      # Animation curves. Home Manager writes every `curve` entry before the
      # rest of the config, so the animations below can name them.
      curve = [
        {
          _args = [
            "fluent_decel"
            {
              type = "bezier";
              points = [
                [
                  0
                  0.2
                ]
                [
                  0.4
                  1
                ]
              ];
            }
          ];
        }
        {
          _args = [
            "easeOutCirc"
            {
              type = "bezier";
              points = [
                [
                  0
                  0.55
                ]
                [
                  0.45
                  1
                ]
              ];
            }
          ];
        }
        {
          _args = [
            "easeOutCubic"
            {
              type = "bezier";
              points = [
                [
                  0.33
                  1
                ]
                [
                  0.68
                  1
                ]
              ];
            }
          ];
        }
        {
          _args = [
            "fade_curve"
            {
              type = "bezier";
              points = [
                [
                  0
                  0.55
                ]
                [
                  0.45
                  1
                ]
              ];
            }
          ];
        }
      ];

      animation = [
        # Windows
        {
          leaf = "windowsIn";
          enabled = false;
        } # window open
        {
          leaf = "windowsOut";
          enabled = false;
        } # window close
        {
          leaf = "windowsMove";
          enabled = true;
          speed = 2;
          bezier = "fluent_decel";
          style = "slide";
        } # moving, dragging, resizing

        # Fade
        {
          leaf = "fadeIn";
          enabled = true;
          speed = 3;
          bezier = "fade_curve";
        } # layers and windows
        {
          leaf = "fadeOut";
          enabled = true;
          speed = 3;
          bezier = "fade_curve";
        }
        {
          leaf = "fadeSwitch";
          enabled = false;
        } # active window change
        {
          leaf = "fadeShadow";
          enabled = true;
          speed = 10;
          bezier = "easeOutCirc";
        }
        {
          leaf = "fadeDim";
          enabled = true;
          speed = 4;
          bezier = "fluent_decel";
        } # dimming of inactive windows

        {
          leaf = "workspaces";
          enabled = true;
          speed = 4;
          bezier = "easeOutCubic";
          style = "fade";
        }
      ];

      config = {
        input = {
          kb_layout = "us(dvp),fi";
          kb_options = "grp:ctrl_space_toggle";
          numlock_by_default = true;
          repeat_delay = 300;
          follow_mouse = 0;
          float_switch_override_focus = 0;
          mouse_refocus = false;
          sensitivity = 0;
          touchpad = {
            natural_scroll = true;
          };
        };

        general = {
          layout = "dwindle";
          gaps_in = 3;
          gaps_out = 6;
          border_size = 2;
          col = {
            active_border = {
              colors = [
                "rgb(98971A)"
                "rgb(CC241D)"
              ];
              angle = 45;
            };
            inactive_border = "rgba(00000000)";
          };
        };

        misc = {
          disable_autoreload = true;
          disable_hyprland_logo = true;
          always_follow_on_dnd = true;
          layers_hog_keyboard_focus = true;
          animate_manual_resizes = false;
          enable_swallow = true;
          focus_on_activate = true;
          middle_click_paste = false;
        };

        dwindle = {
          force_split = 2;
          special_scale_factor = 1.0;
          split_width_multiplier = 1.0;
          use_active_for_splits = true;
          preserve_split = true;
        };

        master = {
          new_status = "master";
          special_scale_factor = 1;
        };

        decoration = {
          rounding = 0;

          blur = {
            enabled = true;
            size = 3;
            passes = 2;
            brightness = 1;
            contrast = 1.4;
            ignore_opacity = true;
            noise = 0;
            new_optimizations = true;
            xray = true;
          };

          shadow = {
            enabled = true;

            offset = "0 2";
            range = 20;
            render_power = 3;
            color = "rgba(00000055)";
          };
        };

        animations = {
          enabled = true;
        };

        binds = {
          movefocus_cycles_fullscreen = true;
        };

        xwayland = {
          force_zero_scaling = true;
        };
      };

      monitor = [
        {
          output = laptopMonitor;
          mode = "preferred";
          position = "auto";
          scale = 1;
        }
        {
          output = "";
          mode = "preferred";
          position = "auto-center-up";
          scale = 0.8;
        }
      ];

      workspace_rule = [
        # No gaps when only one window is on the workspace
        {
          workspace = "w[t1]";
          gaps_out = 0;
          gaps_in = 0;
        }
        {
          workspace = "w[tg1]";
          gaps_out = 0;
          gaps_in = 0;
        }
        {
          workspace = "f[1]";
          gaps_out = 0;
          gaps_in = 0;
        }

        # Workspace 1 belongs to the laptop, the rest to the external monitor
        {
          workspace = "1";
          monitor = laptopMonitor;
          default = true;
        }
        {
          workspace = "2";
          monitor = externalMonitor;
          default = true;
        }
      ]
      ++ map (index: {
        workspace = toString index;
        monitor = externalMonitor;
      }) (lib.range 3 10);

      bind = [
        # show keybinds list
        (bind "${mainMod} + F1" (exec "show-keybinds"))

        # keybindings
        (bind "${mainMod} + Return" (exec terminal))
        (bind "${mainMod} + T" (exec "terminal-editor-dir"))
        (bind "ALT + T" (execRule terminal ''{ float = true, size = "1111 700" }''))
        (bind "${mainMod} + SHIFT + T" (execRule terminal "{ fullscreen = true }"))
        (bind "${mainMod} + B" (execRule browser ''{ workspace = "1 silent" }''))
        (bind "${mainMod} + Q" "hl.dsp.window.close()")
        (bind "${mainMod} + F" ''hl.dsp.window.fullscreen({ mode = "maximized" })'')
        (bind "${mainMod} + SHIFT + F" ''hl.dsp.window.fullscreen({ mode = "maximized" })'')
        (bind "${mainMod} + Space" (exec "toggle-float"))
        (bind "${mainMod} + D" (exec "vicinae vicinae://toggle"))
        (bind "${mainMod} + SHIFT + D" (
          exec "webcord --enable-features=UseOzonePlatform --ozone-platform=wayland"
        ))
        (bind "${mainMod} + SHIFT + S" (
          execRule "SoundWireServer" ''{ workspace = "5 silent" }''
        ))
        (bind "${mainMod} + Escape" (exec "swaylock"))
        (bind "ALT + Escape" (exec "hyprlock"))
        (bind "${mainMod} + SHIFT + Escape" (exec "power-menu"))
        (bind "${mainMod} + P" "hl.dsp.window.pseudo()")
        (bind "${mainMod} + X" ''hl.dsp.layout("togglesplit")'')
        (bind "${mainMod} + E" (exec "nemo"))
        (bind "ALT + E" (execRule "nemo" ''{ float = true, size = "1111 700" }''))
        (bind "${mainMod} + SHIFT + B" (exec "toggle-waybar"))
        (bind "${mainMod} + C" (exec "hyprpicker -a"))
        (bind "${mainMod} + SHIFT + C" (exec "claude-linear"))
        (bind "${mainMod} + CTRL + D" (
          exec "docker ps -aq | xargs -r docker rm -f && notify-send 'Docker' 'Removed all containers' || notify-send -u critical 'Docker' 'Container removal failed'"
        ))
        (bind "${mainMod} + SHIFT + P" (exec "power-mode toggle"))
        (bind "${mainMod} + W" (exec "wallpaper-picker"))
        (bind "${mainMod} + SHIFT + W" (
          execRule "waypaper" ''{ float = true, size = "925 615" }''
        ))
        (bind "${mainMod} + N" (exec "swaync-client -t -sw"))
        (bind "CTRL + SHIFT + Escape" (
          execRule "missioncenter" ''{ workspace = "9" }''
        ))

        # screenshot
        (bind "Print" (exec "screenshot --copy"))
        (bind "${mainMod} + Print" (exec "screenshot --save"))
        (bind "${mainMod} + SHIFT + Print" (exec "screenshot --swappy"))

        # focus floating or tiled windows
        (bind "CTRL + ALT + up" ''hl.dsp.focus({ window = "floating" })'')
        (bind "CTRL + ALT + down" ''hl.dsp.focus({ window = "tiled" })'')

        (bind "${mainMod} + CTRL + c" ''hl.dsp.window.move({ workspace = "empty" })'')

        # media and volume controls
        (bind "XF86AudioPlay" (exec "playerctl play-pause"))
        (bind "XF86AudioNext" (exec "playerctl next"))
        (bind "XF86AudioPrev" (exec "playerctl previous"))
        (bind "XF86AudioStop" (exec "playerctl stop"))

        (bind "${mainMod} + mouse_down" (focusWorkspace "e-1"))
        (bind "${mainMod} + mouse_up" (focusWorkspace "e+1"))

        # clipboard manager
        (bind "${mainMod} + V" (
          exec "vicinae vicinae://extensions/vicinae/clipboard/history"
        ))

        # mouse binding
        (bind "${mainMod} + mouse:272" "hl.dsp.window.drag()")
        (bind "${mainMod} + mouse:273" "hl.dsp.window.resize()")
      ]
      # switch focus, and raise the focused window above its neighbours
      ++ directionBinds mainMod (d: "hl.dsp.focus({ direction = ${str d.dir} })")
      ++ directionBinds mainMod (_: ''hl.dsp.window.alter_zorder({ mode = "top" })'')

      # switch workspace, and move the window to a workspace
      ++ workspaceBinds
      ++ moveToWorkspaceBinds

      # window control
      ++ directionBinds "${mainMod} + SHIFT" (
        d: "hl.dsp.window.move({ direction = ${str d.dir} })"
      )
      ++ directionBinds "${mainMod} + CTRL" (
        d:
        "hl.dsp.window.resize({ x = ${toString d.dx}, y = ${toString d.dy}, relative = true })"
      )
      ++ directionBinds "${mainMod} + ALT" (
        d:
        "hl.dsp.window.move({ x = ${toString d.dx}, y = ${toString d.dy}, relative = true })"
      );

      # autostart
      on = [
        {
          _args = [
            "hyprland.start"
            (mkLuaInline ''
              function()
              ${startupBody}
              end'')
          ];
        }
      ];
    };
  };
}
