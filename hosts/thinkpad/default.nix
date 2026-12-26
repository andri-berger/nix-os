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

  # Packages (all via services.*/hardware.*): upower, tlp, bluez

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

  home-manager.sharedModules = [
    # Monitors for Mango: built-in screen + your dock's screens
    # (position is automatic when x/y are left out)
    {
      wayland.windowManager.mango.settings = {
        monitor_rule = [
          "name:^eDP-1$,scale:1"
          "name:^DP-(9|1[0-3])$,width:1920,height:1200,refresh:60,scale:1.33"
        ];
        # By direction, because the dock's names change (wraps around at the edge)
        bind = [
          "SUPER,a,focusmon,left"
          "SUPER,s,focusmon,right"
          # Move the window there (1: it keeps its tag number)
          "SUPER,w,tagmon,left,1"
          "SUPER,e,tagmon,right,1"
        ];
      };
    }
  ];

  # Low-battery warning, no notifications: at 10% or less and on battery, the
  # keyboard backlight blinks at full brightness (the kernel's timer trigger
  # does the blinking, so nothing keeps running).
  # Checked every 2 min. When charging (or above 10%) the backlight returns to
  # the level it had before. Fn+Space stops the blinking, but it starts again
  # at the next check while the battery is still low.
  # The shell prompt also shows the battery below 15% (modules/cli.nix).
  boot.kernelModules = [ "ledtrig-timer" ];
  systemd.services.battery-led = {
    serviceConfig.Type = "oneshot";
    script = ''
      led=/sys/class/leds/tpacpi::kbd_backlight
      saved=/run/battery-led.level # backlight level before the warning; exists while warning
      low=0
      for bat in /sys/class/power_supply/BAT*; do
        if [ "$(cat "$bat/status")" = Discharging ] && [ "$(cat "$bat/capacity")" -le 10 ]; then
          low=1
        fi
      done

      blink() {
        cat "$led/max_brightness" > "$led/brightness" # blink at full brightness
        echo timer > "$led/trigger"
        echo 500 > "$led/delay_on"
        echo 500 > "$led/delay_off"
      }

      if [ "$low" = 1 ]; then
        if [ ! -e "$saved" ]; then # warning starts
          cat "$led/brightness" > "$saved"
          blink
        elif ! grep -q '\[timer\]' "$led/trigger"; then # stopped (Fn+Space): blink again
          blink
        fi # already blinking: leave it, so it keeps its rhythm
      elif [ -e "$saved" ]; then # warning ends
        echo none > "$led/trigger"
        cat "$saved" > "$led/brightness"
        rm "$saved"
      fi
    '';
  };
  systemd.timers.battery-led = {
    wantedBy = [ "timers.target" ];
    timerConfig = {
      OnBootSec = "1min";
      OnUnitActiveSec = "2min";
    };
  };

  # Set to the NixOS version you first install with; never change it afterwards.
  system.stateVersion = "26.11";
}
