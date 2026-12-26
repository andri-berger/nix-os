# MangoWC (Wayland compositor), translated from your old hyprland.conf.
# Compositor + session + portals come from nixpkgs (programs.mango); the user
# config is written by mango's own Home Manager module, which also checks it
# with `mango -p` at build time and starts graphical-session.target, so
# wpaperd and udiskie (hosts/services.nix) start with the session.
#
# Workspaces: every monitor has its own tags 1-6, switched in pairs: Super+1
# shows tag 1 on all monitors, Super+2 tag 2, and so on (Mango's "synctag").
{
  lib,
  inputs,
  pkgs,
  ...
}:
let
  # Super+1..6 show that tag on all monitors (last value 1 = synctag). No keys
  # to move a window to another tag: each tag has its own fixed apps.
  tagBinds = map (n: "SUPER,${toString n},view,${toString n},1") (lib.range 1 6);
in
{
  # Packages: grim, brightnessctl (below) + mango, greetd, tuigreet,
  # and per user (Home Manager) swaylock
  environment.systemPackages = with pkgs; [
    grim # screenshots
    brightnessctl
  ];

  programs.mango.enable = true;

  # Login screen: small text greeter (tuigreet) on greetd, starts Mango.
  services.greetd = {
    enable = true;
    useTextGreeter = true; # keep boot messages from drawing over it
    settings.default_session.command = "${pkgs.tuigreet}/bin/tuigreet --time --remember --asterisks --cmd mango";
  };
  security.pam.services.swaylock = { }; # lets swaylock check your password

  home-manager.sharedModules = [
    inputs.mango.hmModules.mango
    (
      { config, ... }:
      let
        c = config.lib.stylix.colors; # Stylix palette (hex without #)
        cursor = config.stylix.cursor;
      in
      {
        # DONE
        programs.swaylock = {
          enable = true;
          settings = {
            scaling = "fill";
            image = "/home/andriberger-3/01 Assets/1403197455.jpg";
            ignore-empty-password = true;
            no-unlock-indicator = true;
          };
        };

        # wpaperd: already enabled in viewers.nix
        # Apply new settings right after `nixos-rebuild switch`. Mango's own auto
        # reload misses them: it watches the old file in /nix/store, which never
        # changes, instead of the link in ~/.config.
        xdg.configFile."mango/config.conf".onChange = ''
          for sock in /run/user/$(id -u)/mango-*.sock; do
            [ -S "$sock" ] || continue
            MANGO_INSTANCE_SIGNATURE="$sock" timeout 5 ${pkgs.mango}/bin/mmsg dispatch reload_config || true
          done
        '';

        wayland.windowManager.mango = {
          enable = true;
          package = pkgs.mango;
          autostart_sh = ''
            # add extra startup commands here
          '';

          settings = {
            # Monitors: per host, see hosts/<name>/default.nix

            tag_num = 6;
            tag_rule = [ "id:*,layout_name:tile" ];

            xkb_rules_layout = "ch";
            xkb_rules_variant = "de_nodeadkeys";
            sloppy_focus = 1; # follow_mouse = 1
            mouse_natural_scrolling = 1;
            disable_trackpad = 1;
            cursor_hide_on_keypress = 1;
            cursor_hide_timeout = 3;
            cursor_theme = cursor.name;
            cursor_size = cursor.size;

            gap_inner_horizontal = 4;
            gap_inner_vertical = 4;
            gap_outer_horizontal = 8;
            gap_outer_vertical = 8;
            border_px = 0;
            border_radius = 0;
            focused_opacity = 0.94;
            unfocused_opacity = 0.94;
            shadows = 1;
            shadow_only_floating = 0;
            shadows_size = 4;
            shadows_color = "0x1a1a1aee";
            blur = 1;
            blur_params_radius = 3;
            blur_params_num_passes = 1;
            animations = 0;
            layer_animations = 0;
            focus_color = "0x${c.base0D}ff";
            border_color = "0x${c.base03}ff";
            urgent_color = "0x${c.base08}ff";
            root_color = "0x${c.base00}ff";

            new_is_master = 0;
            default_master_factor = 0.5;

            bind = [
              "SUPER+SHIFT,1,spawn,systemctl poweroff"
              "SUPER+SHIFT,2,spawn,systemctl reboot"
              "SUPER+SHIFT,3,quit"
              "SUPER+SHIFT,4,spawn,systemctl hibernate"
              "SUPER+SHIFT,5,spawn,systemctl suspend"
              "SUPER+SHIFT,6,spawn,swaylock"
              # Super+T / Super+G stay free: Ghostty scrolls with them (viewers.nix)

              "SUPER,q,killclient"
              "SUPER,r,togglemaximizescreen"
              "SUPER,d,focusstack,prev"
              "SUPER,f,focusstack,next"

              "SUPER,y,spawn,ghostty +new-window"
              "SUPER,x,spawn,firefox"
              "SUPER,c,spawn,firefox-profile2"
              "SUPER,v,spawn,tor-browser"
              # Super+B: KeePassXC, see secrets/backup.nix
              # Monitors: Super+A/S focus the left/right screen, Super+W/E move the
              # window there, see hosts/<name>/default.nix.
              "SUPER,Up,spawn,wpctl set-volume -l 1 @DEFAULT_AUDIO_SINK@ 5%+"
              "SUPER,Down,spawn,wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%-"
            ]
            ++ tagBinds; # workspaces 1-6, see top of file

            bindl = [
              "NONE,XF86AudioRaiseVolume,spawn,wpctl set-volume -l 1 @DEFAULT_AUDIO_SINK@ 5%+"
              "NONE,XF86AudioLowerVolume,spawn,wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%-"
              "NONE,XF86AudioMute,spawn,wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle"
              "NONE,XF86AudioMicMute,spawn,wpctl set-mute @DEFAULT_AUDIO_SOURCE@ toggle"
              "NONE,XF86MonBrightnessUp,spawn,brightnessctl -e4 -n2 set 5%+"
              "NONE,XF86MonBrightnessDown,spawn,brightnessctl -e4 -n2 set 5%-"
            ];

            # Typst preview (Firefox, app id "typst-preview"): open without taking focus
            window_rule = [ "is_open_silent:1,app_id:^typst-preview$" ];
          };
        };
      }
    )
  ];
}
