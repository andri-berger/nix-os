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

  services.upower = {
    enable = true;
    percentageAction = 3;
    percentageCritical = 5;
    usePercentageForPolicy = true;
    criticalPowerAction = "HybridSleep";
  };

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

  home-manager.sharedModules = [
    # Monitors for Mango: built-in screen + your dock's screens
    # (position is automatic when x/y are left out)
    {
      wayland.windowManager.mango.settings = {
        monitor_rule = [
          "name:^eDP-1$,scale:1"
          "name:^DP-(9|1[0-3])$,width:1920,height:1200,refresh:60,scale:1.33"
        ];
        # By direction, so the keys also work on the laptop screen alone:
        # Super+A/S focus the window left/right, Super+W/E swap with it.
        # Docked, both continue onto the neighbouring monitor at the screen edge.
        focus_cross_monitor = 1;
        exchange_cross_monitor = 1;
        bind = [
          "SUPER,a,focusdir,left"
          "SUPER,s,focusdir,right"
          "SUPER,w,exchange_client,left"
          "SUPER,e,exchange_client,right"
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
