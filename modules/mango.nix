# MangoWC (Wayland compositor), translated from your old hyprland.conf.
# Compositor + session + portals come from nixpkgs (programs.mango); the user
# config is written by mango's own Home Manager module, which also checks it
# with `mango -p` at build time and starts graphical-session.target, so
# wpaperd and udiskie (hosts/services.nix) start with the session (mako via D-Bus).
#
# Workspaces: every monitor has its own tags 1-5, switched in pairs: Super+1
# shows tag 1 on all monitors, Super+2 tag 2, and so on (Mango's "synctag").
{
  lib,
  inputs,
  pkgs,
  ...
}:
let
  # Super+1..5 show that tag on all monitors, Super+Alt+1..5 move the window
  # there (on its own monitor) and all monitors follow. Last value 1 = synctag.
  tagBinds = lib.concatMap (n: [
    "SUPER,${toString n},view,${toString n},1"
    "SUPER+ALT,${toString n},tag,${toString n},1"
  ]) (lib.range 1 5);
in
{
  # Packages: grim, brightnessctl (below) + mango, greetd, tuigreet,
  # and per user (Home Manager) mako, swaylock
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
        # Background services (were exec-once in Hyprland). They are systemd user
        # services tied to the session, so they start/stop with Mango.
        # Notifications: mako (colours from Stylix). Started by D-Bus on the first
        # notification, so it needs no autostart at all.
        services.mako = {
          enable = true;
          # Colours, font and the critical border colour come from Stylix.
          settings = {
            anchor = "top-right";
            layer = "overlay"; # also above fullscreen apps
            width = 360;
            padding = "10";
            margin = "10";
            border-size = 2; # shows urgency (critical = red)
            border-radius = 0;
            max-icon-size = 32;
            max-visible = 5;
            default-timeout = 5000; # ms
            group-by = "app-name";
            # Critical stays until dismissed
            "urgency=critical".default-timeout = 0;
            # Do not disturb: Super+B (makoctl mode -t do-not-disturb)
            "mode=do-not-disturb".invisible = 1;
          };
        };
        # Screen lock (colours from Stylix), on Super+L
        programs.swaylock.enable = true;

        # wpaperd: already enabled in viewers.nix

        wayland.windowManager.mango = {
          enable = true;
          package = pkgs.mango; # same version as the NixOS module
          # Runs on startup; also hands the session to systemd (starts the services above).
          autostart_sh = ''
            # add extra startup commands here
          '';

          settings = {
            # Monitors: per host, see hosts/<name>/default.nix

            # Workspaces -> tags (1-5 on every monitor, plus 10 for KeePassXC)
            tag_num = 10;
            tag_rule = [ "id:*,layout_name:tile" ];

            # Input
            xkb_rules_layout = "ch";
            xkb_rules_variant = "de_nodeadkeys";
            sloppy_focus = 1; # follow_mouse = 1
            mouse_natural_scrolling = 1;
            disable_trackpad = 1; # your ThinkPad touchpad was disabled
            cursor_hide_on_keypress = 1;
            cursor_hide_timeout = 3;
            cursor_theme = cursor.name;
            cursor_size = cursor.size;

            # Look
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
            # Colours from Stylix (only visible if you turn borders on)
            focus_color = "0x${c.base0D}ff";
            border_color = "0x${c.base03}ff";
            urgent_color = "0x${c.base08}ff";
            root_color = "0x${c.base00}ff";

            # Master layout: new windows go to the stack, 50/50 split
            new_is_master = 0;
            default_master_factor = 0.5;
            circle_layout = "tile,right_tile,vertical_tile,center_tile";

            bind = [
              # System, mildest to most drastic. No idle timers: the machine
              # only locks, sleeps or turns off when you press one of these.
              "SUPER+SHIFT,1,spawn,swaylock" # lock (also Super+L)
              "SUPER+SHIFT,2,spawn,systemctl suspend" # sleep in RAM, wakes instantly
              "SUPER+SHIFT,3,spawn,systemctl hybrid-sleep" # suspend + saved to disk
              "SUPER+SHIFT,4,spawn,systemctl hibernate" # saved to disk, power off
              "SUPER+SHIFT,5,quit" # log out (back to the login screen)
              "SUPER+SHIFT,6,spawn,systemctl reboot"
              "SUPER+SHIFT,7,spawn,systemctl poweroff"

              # Tools
              "SUPER+SHIFT,8,spawn_shell,~/.config/mango/scripts/notify.sh"
              "SUPER+SHIFT,9,spawn_shell,~/.config/mango/scripts/timer.sh"
              "SUPER+SHIFT,0,spawn_shell,~/.config/mango/scripts/redori.sh"
              "NONE,Print,spawn_shell,grim ~/$(date +%s).png" # screenshot

              # Windows and layout
              "SUPER,l,spawn,swaylock"
              # Notifications (mako)
              "SUPER,n,spawn,makoctl dismiss"
              "SUPER+SHIFT,n,spawn,makoctl restore"
              "SUPER,b,spawn,makoctl mode -t do-not-disturb"
              "SUPER,q,killclient"
              "SUPER,w,togglemaximizescreen" # Hyprland: fullscreen, 1
              "SUPER,r,switch_layout" # Hyprland: orientationnext
              "SUPER,a,focusstack,prev"
              "SUPER,s,focusstack,next"

              # Apps
              # Ghostty: new window in the Home Manager service (started on demand
              # via D-Bus), which `nixos-rebuild switch` reloads with the new config.
              # A plain `ghostty` would start its own process that never gets reloaded.
              "SUPER,y,spawn,ghostty +new-window"
              "SUPER,x,spawn,firefox"
              "SUPER,c,spawn,chromium"
              "SUPER,v,spawn,tor-browser"

              # Monitors: focus the left/right screen, or move the window there
              # (last value 1: it keeps its tag number)
              "SUPER,d,focusmon,left"
              "SUPER,f,focusmon,right"
              "SUPER+SHIFT,g,tagmon,left,1"
              "SUPER+SHIFT,h,tagmon,right,1"

              # KeePassXC, waiting on tag 10 (see secrets/backup.nix)
              "SUPER,0,view,10,1"

              # Volume (when the keyboard has no volume keys)
              "SUPER,Up,spawn,wpctl set-volume -l 1 @DEFAULT_AUDIO_SINK@ 5%+"
              "SUPER,Down,spawn,wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%-"
            ]
            ++ tagBinds; # workspaces 1-5, see top of file

            # Media keys (also work on the lock screen)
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
