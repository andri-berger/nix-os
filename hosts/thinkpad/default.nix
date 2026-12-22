# ThinkPad laptop.
{ hostname, pkgs, ... }:
{
  imports = [
    ./hardware-configuration.nix
    ../default.nix
    ../user.nix
    ../services.nix
    ../../modules/browsers.nix
    ../../modules/theme.nix
    ../../modules/mango.nix
    ../../secrets/backup.nix
  ];

  networking.hostName = hostname;

  # Packages (all via services.*/hardware.*): upower, tlp, bluez,
  # and libnotify for the battery warning

  # Laptop bits
  # Battery info; at 3% the laptop hibernates (saves everything to disk).
  services.upower = {
    enable = true;
    percentageCritical = 5;
    percentageAction = 3;
    criticalPowerAction = "Hibernate";
  };

  # Lid closed: suspend, and after 1 h switch to hibernate (on battery).
  # On power: just suspend. Docked with external screens: nothing (default).
  services.logind.settings.Login = {
    HandleLidSwitch = "suspend-then-hibernate";
    HandleLidSwitchExternalPower = "suspend";
  };
  systemd.sleep.settings.Sleep.HibernateDelaySec = "1h";

  # Hibernation resumes from the swap partition in hardware-configuration.nix.
  # Only if resume doesn't work, set it explicitly (UUID from `lsblk -f`):
  # boot.resumeDevice = "/dev/disk/by-uuid/<swap-uuid>";

  # Power: TLP, charging only between 75% and 80% to protect the battery.
  # Full charge once (e.g. before a trip): `sudo tlp fullcharge`.
  services.power-profiles-daemon.enable = false; # conflicts with TLP
  services.tlp = {
    enable = true;
    settings = {
      START_CHARGE_THRESH_BAT0 = 75;
      STOP_CHARGE_THRESH_BAT0 = 80;
    };
  };
  hardware.bluetooth.enable = true;
  # services.fprintd.enable = true; # fingerprint reader, if your model has one

  # Low-battery warning: every 2 min while logged in, a notification (shown by
  # mako, stays until dismissed) when the battery is at 10% or less and discharging.
  # Workspaces: each screen has its own 1-10 (Mango default). Your old Hyprland
  # split pinned 1-6 to the laptop and 7-10 to the dock, but the dock's names
  # change (DP-9..13). To pin anyway, after checking the names with `wlr-randr`:
  # mango.workspaces = {
  #   eDP-1 = [ 1 2 3 4 5 6 ];
  #   DP-12 = [ 7 8 ];
  #   DP-13 = [ 9 10 ];
  # };

  home-manager.sharedModules = [
    # Monitors for Mango: built-in screen + your dock's screens
    # (position is automatic when x/y are left out)
    {
      wayland.windowManager.mango.settings.monitor_rule = [
        "name:^eDP-1$,scale:1"
        "name:^DP-(9|1[0-3])$,width:1920,height:1200,refresh:60,scale:1.33"
      ];
    }
    {
      systemd.user.services.battery-warn.Service = {
        Type = "oneshot";
        ExecStart = pkgs.writeShellScript "battery-warn" ''
          for bat in /sys/class/power_supply/BAT*; do
            cap=$(cat "$bat/capacity")
            if [ "$(cat "$bat/status")" = Discharging ] && [ "$cap" -le 10 ]; then
              ${pkgs.libnotify}/bin/notify-send -u critical "Battery low" "$cap% left"
            fi
          done
        '';
      };
      systemd.user.timers.battery-warn = {
        Unit.PartOf = [ "graphical-session.target" ];
        Timer = {
          OnActiveSec = "1min";
          OnUnitActiveSec = "2min";
        };
        Install.WantedBy = [ "graphical-session.target" ];
      };
    }
  ];

  # Set to the NixOS version you first install with; never change it afterwards.
  system.stateVersion = "26.11";
}
