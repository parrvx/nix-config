{
  lib,
  myPkgs,
  pkgs,
  theme,
  ...
}:
let
  # Password menu script via Fuzzel with isolated PATH
  passageMenu = pkgs.writeShellScriptBin "passage-menu" ''
    export PASSAGE_AGE_KEY_FILE="$HOME/.config/sops/age/keys.txt"
    export PASSAGE_DIR="$HOME/.passage"

    export PATH="${
      pkgs.lib.makeBinPath [
        pkgs.passage
        pkgs.fuzzel
        pkgs.wl-clipboard-rs
        pkgs.libnotify
        pkgs.findutils
        pkgs.gnused
      ]
    }:$PATH"

    SECRET=$(find "$PASSAGE_DIR" -type f -name "*.age" | sed "s|^$PASSAGE_DIR/||; s|\.age$||" | fuzzel --dmenu -p "  Passage: ")
    if [ -n "$SECRET" ]; then
      passage -c "$SECRET"
      notify-send "Passage" "Password for '$SECRET' copied to clipboard!"
    fi
  '';

  # Dynamically generates bindings for tags 1..9 + tag 0 (all)
  tagBindings =
    builtins.concatLists (
      builtins.genList (
        i:
        let
          n = toString (i + 1);
          mask = toString (builtins.foldl' (acc: _: acc * 2) 1 (builtins.genList (x: x) i));
        in
        [
          "Super ${n} set-focused-tags ${mask}"
          "Super+Shift ${n} set-view-tags ${mask}"
          "Super+Control ${n} toggle-focused-tags ${mask}"
          "Super+Shift+Control ${n} toggle-view-tags ${mask}"
        ]
      ) 9
    )
    ++ [
      "Super 0 set-focused-tags 4294967295"
      "Super+Shift 0 set-view-tags 4294967295"
    ];
in
{
  wayland.windowManager.river = {
    enable = true;

    # Ensures systemd --user receives the Wayland environment once per session
    systemd.variables = [
      "WAYLAND_DISPLAY"
      "XDG_CURRENT_DESKTOP"
    ];

    extraSessionVariables = {
      "KIND_EXPERIMENTAL_PROVIDER" = "podman";
      "QT_QPA_PLATFORM" = "wayland;xcb";
      "QT_WAYLAND_DISABLE_WINDOWDECORATION" = "1";
      "MOZ_ENABLE_WAYLAND" = "1";
      "_JAVA_AWT_WM_NONREPARENTING" = "1";
    };

    settings = {
      # Behavior & Appearance
      attach-mode = "bottom";
      focus-follows-cursor = "disabled";
      hide-cursor = {
        when-typing = "enabled";
        timeout = 5000;
      };
      keyboard-layout = "-options 'caps:escape' br";
      set-repeat = "50 300";

      background-color = "0x${theme.strip theme.bg}";
      border-color-focused = "0x${theme.strip theme.cyan}";
      border-color-unfocused = "0x${theme.strip theme.bg}";

      default-layout = "rivertile";

      # Touchpad
      input."pointer-1267-228-Elan_Touchpad" = {
        tap = "enabled";
      };

      # Passthrough mode (useful for VMs in virt-manager or remote sessions)
      declare-mode = [ "passthrough" ];

      # Mouse bindings
      map-pointer.normal = {
        "Super BTN_LEFT" = "move-view";
        "Super BTN_RIGHT" = "resize-view";
        "Super BTN_MIDDLE" = "toggle-float";
      };

      # Main keybindings (automatically merges with wlr.nix as it is a list)
      map = {
        normal = [
          # Apps and utilities (uses footclient instead of foot to save RAM)
          "Super X spawn fuzzel"
          "Super W spawn qutebrowser"
          "Super+Shift Return spawn '${pkgs.foot}/bin/footclient -e ${lib.getExe myPkgs.mytmux} new-session'"
          "Super+Shift P spawn '${passageMenu}/bin/passage-menu'"
          "Super+Shift S spawn 'grim -g \"$(slurp)\" - | wl-copy'"
          "Super+Shift R spawn '~/.config/river/init'"
          "Super+Alt Return spawn footclient"

          # Audio
          "Super+Alt = spawn 'pulsemixer --change-volume +5'"
          "Super+Alt - spawn 'pulsemixer --change-volume -5'"
          "Super+Alt 0 spawn 'pulsemixer --toggle-mute'"

          # Window and focus management
          "Super C close"
          "Super Return zoom"
          "Super Space toggle-float"
          "Super F toggle-fullscreen"
          "Super F11 enter-mode passthrough"

          "Super J focus-view next"
          "Super K focus-view previous"
          "Super+Shift J swap next"
          "Super+Shift K swap previous"

          # Monitors
          "Super Period focus-output next"
          "Super Comma focus-output previous"
          "Super+Shift Period send-to-output next"
          "Super+Shift Comma send-to-output previous"

          # rivertile layout
          "Super H send-layout-cmd rivertile 'main-ratio -0.05'"
          "Super L send-layout-cmd rivertile 'main-ratio +0.05'"
          "Super+Shift H send-layout-cmd rivertile 'main-count +1'"
          "Super+Shift L send-layout-cmd rivertile 'main-count -1'"
          "Super Up send-layout-cmd rivertile 'main-location top'"
          "Super Right send-layout-cmd rivertile 'main-location right'"
          "Super Down send-layout-cmd rivertile 'main-location bottom'"
          "Super Left send-layout-cmd rivertile 'main-location left'"

          # Floating windows (move, snap, and resize)
          "Super+Alt H move left 100"
          "Super+Alt J move down 100"
          "Super+Alt K move up 100"
          "Super+Alt L move right 100"
          "Super+Alt+Control H snap left"
          "Super+Alt+Control J snap down"
          "Super+Alt+Control K snap up"
          "Super+Alt+Control L snap right"
          "Super+Alt+Shift H resize horizontal -100"
          "Super+Alt+Shift J resize vertical 100"
          "Super+Alt+Shift K resize vertical -100"
          "Super+Alt+Shift L resize horizontal 100"
        ]
        ++ tagBindings;

        passthrough = [
          "Super F11 enter-mode normal"
        ];
      };
    };

    # Only imperative logic requiring process/loop control on init
    extraConfig = ''
      # Media and brightness keys (active both unlocked and locked)
      for mode in normal locked; do
        riverctl map $mode None XF86Eject spawn 'eject -T'
        riverctl map $mode None XF86AudioMedia spawn 'playerctl play-pause'
        riverctl map $mode None XF86AudioPlay  spawn 'playerctl play-pause'
        riverctl map $mode None XF86AudioPrev  spawn 'playerctl previous'
        riverctl map $mode None XF86AudioNext  spawn 'playerctl next'
        riverctl map $mode None XF86MonBrightnessUp   spawn 'brightnessctl set +5%'
        riverctl map $mode None XF86MonBrightnessDown spawn 'brightnessctl set 5%-'
      done

      # Safely restart wallpaper when reloading River (Super+Shift+R)
      pkill -x swaybg || true
      swaybg -i ${../../../../assets/nightcitty.jpg} -m fill &

      # Safely restart rivertile when reloading River (Super+Shift+R)
      pkill -x rivertile || true
      rivertile -view-padding 0 -outer-padding 0 &
    '';
  };

  # Remove redundant GTK3 decorations on Wayland
  xdg.configFile."gtk-3.0/gtk.css".text = ''
    headerbar.default-decoration {
      margin-bottom: 50px;
      margin-top: -100px;
    }
    window.csd,
    window.csd decoration {
      box-shadow: none;
    }
  '';
}
