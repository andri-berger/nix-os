# NixOS internals shared by every host: boot, Nix, store cleanup, auto-upgrade,
# systemd, locale. Only built-in NixOS options here; everything that comes from
# an external module or app lives in modules/. Imported by hosts/<name>/default.nix.
{ inputs, ... }:
let
  # This repo on GitHub (the machine updates from what is pushed there).
  repo = "github:andri-berger/nix-os";
in
{
  # Packages: git (programs.git, below); the rest come from the modules


  # No SSH server, nothing listens. Only the host key file agenix decrypts with is
  # created if it is missing, with the right name and permissions. On a fresh
  # install, replace its contents with the key from KeePassXC (README). An
  # existing key is never overwritten.
  services.openssh = {
    enable = false;
    generateHostKeys = true;
    hostKeys = [
      {
        type = "ed25519";
        path = "/etc/ssh/ssh_host_ed25519_key";
      }
    ];
  };

  hardware.graphics.enable = true;
  security.sudo.extraConfig = "Defaults timestamp_timeout=30";

  # Same bootloader on every host (UEFI + systemd-boot).
  boot.loader.systemd-boot.enable = true;
  boot.loader.efi.canTouchEfiVariables = true;
  # Show at most 10 old generations in the boot menu, so /boot doesn't fill up.
  boot.loader.systemd-boot.configurationLimit = 10;

  nix.settings = {
    experimental-features = [ "nix-command" "flakes" ];
    trusted-users = [ "@wheel" ];
  };

  console.keyMap = "sg";

  # Pin the flake's nixpkgs for `nix shell nixpkgs#...` and legacy <nixpkgs>.
  nix.registry.nixpkgs.flake = inputs.nixpkgs;
  nix.nixPath = [ "nixpkgs=${inputs.nixpkgs}" ];

  # Garbage collection: weekly, keep 14 days of old generations for rollback.
  nix.gc = {
    automatic = true;
    dates = "weekly";
    options = "--delete-older-than 14d";
    persistent = true; # catch up if the machine was off
  };

  # Deduplicate the Nix store weekly (cheaper than doing it on every build).
  nix.optimise.automatic = true;


  # Automatic upgrade, daily: builds this host's config from GitHub, exactly
  # as pushed, with the versions in flake.lock (nothing floats). Updates of all
  # inputs, nixpkgs included (security fixes!), only come with
  # `nix flake update` + push, so do that regularly.
  # operation = "boot": the new system becomes active at your next reboot, never
  # in the running session; the previous one stays in the boot menu. No automatic reboot.
  system.autoUpgrade = {
    enable = true;
    flake = repo;
    flags = [ "--no-write-lock-file" ];
    operation = "boot";
    dates = "daily";
    randomizedDelaySec = "45min";
    persistent = true;
    allowReboot = false;
  };

  # systemd: only what differs from the defaults.
  services.journald.settings.Journal.SystemMaxUse = "500M"; # cap the log size on disk
  systemd.settings.Manager.DefaultTimeoutStopSec = "15s"; # don't wait 90s on a hanging service at shutdown

  time.timeZone = "Europe/Zurich";
  i18n.defaultLocale = "de_CH.UTF-8";

  # System-wide git, so root and a fresh machine (before Home Manager runs)
  # can clone and pull this flake. Personal git settings live in modules/cli.nix.
  programs.git.enable = true;
}

