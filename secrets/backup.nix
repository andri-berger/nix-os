# Data that leaves this machine, and the secrets it needs:
#   agenix: decrypts secrets/*.age at boot (restic password, AWS keys, ...)
#   1. backup: nightly restic backup to S3 (replaces resticprofile + its
#      systemd units). Runs as root at 22:00; `sudo restic-default snapshots`
#      etc. for manual use. Turns itself on once both secrets exist (README):
#        secrets/restic-password.age  the repository password (one line)
#        secrets/restic-aws.age       AWS_ACCESS_KEY_ID=...
#                                     AWS_SECRET_ACCESS_KEY=...
#   2. syncthing: keeps folders in sync between the thinkpad and the thinktop.
#      Keeps this machine's device ID across reinstalls once these exist (README):
#        secrets/syncthing-<host>-cert.age  ~/.config/syncthing/cert.pem
#        secrets/syncthing-<host>-key.age   ~/.config/syncthing/key.pem
#   3. passwords: KeePassXC + browser extension (Firefox). The .kdbx
#      file is meant to live in a Syncthing folder (see folders below), phone
#      included (KeePassDX / Keepass2Android open the same file).
#   4. ssh key: the same key for you on every reinstall of this host
#      (public half in keys.nix), once this exists (README):
#        secrets/ssh-<host>-andriberger.age  ~/.ssh/id_ed25519
{
  config,
  lib,
  pkgs,
  inputs,
  hostname,
  ...
}:
let
  enabled = builtins.pathExists ./restic-password.age && builtins.pathExists ./restic-aws.age;
  # Per host: each machine needs its own Syncthing identity.
  stCert = ./. + "/syncthing-${hostname}-cert.age";
  stKey = ./. + "/syncthing-${hostname}-key.age";
  stIdentity = builtins.pathExists stCert && builtins.pathExists stKey;
  # Your SSH key on this host: public half (keys.nix), private half
  sshKey = (import ./keys.nix).${hostname}.andriberger;
  sshSecret = ./. + "/ssh-${hostname}-andriberger.age";
  # Super+B: go to the KeePassXC window, or start it first if it isn't running.
  show-keepassxc = pkgs.writeShellApplication {
    name = "show-keepassxc";
    runtimeInputs = [
      pkgs.jq
      pkgs.mango # mmsg
    ];
    text = ''
      # "id tag" of the main window
      window() {
        mmsg get all-clients | jq -r \
          'first(.clients[] | select(.appid == "org.keepassxc.KeePassXC")) | "\(.id) \(.tags[0])"'
      }
      read -r id tag < <(window) || systemctl --user start keepassxc
      for _ in $(seq 50); do # wait up to 10 s
        [ -n "$id" ] && break
        sleep 0.2
        read -r id tag < <(window) || true
      done
      [ -n "$id" ] || exit 1
      mmsg dispatch "view,$tag,1" # on all monitors, like Super+1..6
      mmsg dispatch "focusid client,$id"
    '';
  };
in
{
  imports = [ inputs.agenix.nixosModules.default ];

  # Packages: agenix (below) + restic, syncthing (services.*)

  config = lib.mkMerge [
    # agenix: decrypts secrets/*.age at boot with this host's SSH key (see README).
    {
      environment.systemPackages = [
        inputs.agenix.packages.${pkgs.stdenv.hostPlatform.system}.default
      ];
      # The agenix command reads its rules from here instead of secrets.nix
      # (relative path: run it in secrets/).
      environment.variables.RULES = "agenix-rules.nix";
      age.identityPaths = [ "/etc/ssh/ssh_host_ed25519_key" ];
      # Another secret: age.secrets.<name>.file = ./<name>.age;
    }

    # 1. Backup
    (lib.mkIf enabled {
      age.secrets.restic-password.file = ./restic-password.age;
      age.secrets.restic-aws.file = ./restic-aws.age;

      services.restic.backups.default = {
        repository = "s3:s3.amazonaws.com/andriberger.de";
        passwordFile = config.age.secrets.restic-password.path;
        environmentFile = config.age.secrets.restic-aws.path;
        initialize = false;

        paths = [
          "/home/andriberger-0"
          "/home/andriberger-1"
          "/home/andriberger-2"
          "/home/andriberger-3"
        ];
        extraBackupArgs = [
          "--verbose"
          "--skip-if-unchanged"
          "--exclude-caches"
          "--tag scripted"
        ];

        pruneOpts = [
          "--tag scripted"
          "--keep-daily 7"
          "--keep-weekly 4"
          "--keep-monthly 6"
          "--keep-yearly 1"
        ];

        timerConfig = {
          OnCalendar = "00:15";
          Persistent = true;
        };
        progressFps = 1;
      };

      systemd.services.restic-backups-default = {
        environment.AWS_DEFAULT_REGION = "eu-central-1";
        serviceConfig.SuccessExitStatus = 3;
      };
    })

    # 2. Syncthing, runs as your user. Web UI: http://127.0.0.1:8384 (this machine only,
    # so no GUI password needed; if you ever expose it, use guiPasswordFile + agenix).
    # Devices and folders are set here and on every rebuild override GUI changes,
    # so both machines stay identical. Device IDs are not secret: get each one with
    # `syncthing --device-id` (or in the web UI), fill them in and uncomment.
    {
      services.syncthing = {
        enable = true;
        user = "andriberger"; # same user as in hosts/user.nix
        dataDir = "/home/andriberger";
        configDir = "/home/andriberger/.config/syncthing";
        openDefaultPorts = true; # 22000 TCP/UDP for syncing, 21027 UDP for discovery
        overrideDevices = true;
        overrideFolders = true;
        settings = {
          options.urAccepted = -1; # no usage reporting
          devices = {
            thinkpad.id = "VHE5V4E-WG7SHVF-44X3373-FL6WUHQ-XAZFORF-D3V3CNY-Y6MREAF-SWDGFAC";
            thinktop.id = "2ZOHELN-5T5U7X5-PDGGHZH-NKOHUM4-MMJUMWR-KNXWG6Q-VZK6QHA-GFG6GQ4";
          };
          folders = {
            # documents = {
            #   path = "/home/andriberger/Documents";
            #   devices = [ "thinkpad" "thinktop" ];
            # };
            # KeePassXC database (add the phone under devices first):
            # passwords = {
            #   path = "/home/andriberger/Passwords";
            #   devices = [ "thinkpad" "thinktop" "phone" ];
            # };
          };
        };
      };
    }

    # 3. Passwords: KeePassXC. Browser integration only works while KeePassXC
    # runs and the database is open; pair each browser once (stored in the .kdbx).
    {
      # Browser extension, installed automatically (same way as Vimium in modules/browsers.nix)
      programs.firefox.policies.ExtensionSettings."keepassxc-browser@keepassxc.org" = {
        installation_mode = "force_installed";
        install_url = "https://addons.mozilla.org/firefox/downloads/latest/keepassxc-browser/latest.xpi";
      };

      # Lets the extension talk to KeePassXC (native messaging). Firefox is
      # set up system-wide, so the manifest is registered here, not by KeePassXC
      # itself (see Browser.UpdateBinaryPath below).
      programs.firefox.nativeMessagingHosts.packages = [ pkgs.keepassxc ];

      home-manager.sharedModules = [
        (
          { config, ... }:
          {
            # Not started at login: Super+B starts it on tag 5 and shows it. The
            # browser extension finds it from then on, until you close it.
            systemd.user.services.keepassxc = {
              Unit = {
                Description = "KeePassXC (for the browser extension)";
                PartOf = [ "graphical-session.target" ];
                After = [ "graphical-session.target" ];
              };
              Service = {
                ExecStart = "${config.programs.keepassxc.package}/bin/keepassxc";
                Restart = "on-failure";
              };
            };
            wayland.windowManager.mango.settings = {
              window_rule = [ "tags:5,is_open_silent:1,app_id:^org.keepassxc.KeePassXC$" ];
              bind = [ "SUPER,b,spawn,${show-keepassxc}/bin/show-keepassxc" ];
            };

            programs.keepassxc = {
              enable = true;
              # Written to ~/.config/keepassxc/keepassxc.ini, read-only: changes in
              # the GUI settings are not saved (KeePassXC warns about it), set them here.
              # All keys: https://github.com/keepassxreboot/keepassxc/blob/develop/src/core/Config.cpp
              settings = {
                Browser = {
                  Enabled = true;
                  UpdateBinaryPath = false; # manifests come from Nix (above)
                };
                Security = {
                  LockDatabaseIdle = true;
                  LockDatabaseIdleSeconds = 600; # 10 min, same as swaylock
                  LockDatabaseScreenLock = true; # lock with the screen (Super+Shift+6)
                  ClearClipboardTimeout = 20; # seconds
                };
                General = {
                  AutoSaveAfterEveryChange = true; # Syncthing picks up every change
                  AutoReloadOnChange = true; # reload when Syncthing brings a new version
                };
              };
            };
          }
        )
      ];
    }

    # Syncthing identity from agenix (copied into configDir when Syncthing starts)
    (lib.mkIf stIdentity {
      age.secrets.syncthing-cert.file = stCert;
      age.secrets.syncthing-key.file = stKey;
      services.syncthing = {
        cert = config.age.secrets.syncthing-cert.path;
        key = config.age.secrets.syncthing-key.path;
      };
    })

    # 4. SSH key (client only, there is no SSH server). The private key is a
    # link to the decrypted secret in /run/agenix, readable only by you.
    {
      age.secrets = lib.optionalAttrs (builtins.pathExists sshSecret) {
        ssh-andriberger = {
          file = sshSecret;
          path = "/home/andriberger/.ssh/id_ed25519";
          owner = "andriberger";
          mode = "0400";
        };
      };

      # ~/.ssh owned by you (agenix creates it as root otherwise), and the
      # public key next to the private one. Same for ~/.config: on a fresh
      # install Syncthing's key copy (runs as root) would create it before
      # Home Manager does, and Home Manager then fails with "Permission denied".
      systemd.tmpfiles.rules = [
        "d /home/andriberger/.ssh 0700 andriberger users -"
        "d /home/andriberger/.config 0755 andriberger users -"
      ]
      ++ lib.optional (
        sshKey != null
      ) "L+ /home/andriberger/.ssh/id_ed25519.pub - - - - ${pkgs.writeText "id_ed25519.pub" "${sshKey}\n"}";
    }
  ];
}
