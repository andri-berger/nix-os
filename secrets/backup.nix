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
#   3. passwords: KeePassXC + browser extension (Firefox, Chromium). The .kdbx
#      file is meant to live in a Syncthing folder (see folders below), phone
#      included (KeePassDX / Keepass2Android open the same file).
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
  # Screen that owns tag 10 when tags are pinned (modules/mango.nix), else null.
  ws = config.mango.workspaces;
  tag10Monitor = lib.findFirst (m: lib.elem 10 ws.${m}) null (lib.attrNames ws);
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
        initialize = false; # repo already exists

        paths = [
          "/home/andriberger"
          # From your old machine (other users / old home), add back if they exist:
          # "/home/admin" "/home/admin-1" "/home/admin-2" "/home/blinux-3"
        ];
        exclude = [
          "/home/andriberger/_java-00"
          "/home/andriberger/_java-01"
          "**/google-chrome"
          "**/node_modules"
          "**/__pycache__"
          "**/.ruff_cache"
          "**/.cache"
          "**/.venv"
        ];
        extraBackupArgs = [
          "--verbose"
          "--skip-if-unchanged"
          "--exclude-caches"
          "--tag scripted"
        ];

        # Retention: forget + prune after each backup, only this job's snapshots.
        pruneOpts = [
          "--tag scripted"
          "--keep-daily 7"
          "--keep-weekly 4"
          "--keep-monthly 6"
          "--keep-yearly 1"
        ];

        timerConfig = {
          OnCalendar = "22:00";
          Persistent = true; # catch up if the machine was off
        };
        progressFps = 1;
      };

      systemd.services.restic-backups-default = {
        environment.AWS_DEFAULT_REGION = "eu-central-1";
        # restic exit 3 = some files unreadable but snapshot created: count as success.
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
            thinkpad.id = "XVHE5V4E-WG7SHVF-44X3373-FL6WUHQ-XAZFORF-D3V3CNY-Y6MREAF-SWDGFAC";
            thinktop.id = "XVHE5V4E-WG7SHVF-44X3373-FL6WUHQ-XAZFORF-D3V3CNY-Y6MREAF-SWDGFAC";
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
      programs.chromium.extensions = [ "oboonakemofpalcgghocfoadofidjkkk" ]; # KeePassXC-Browser

      # Lets the extension talk to KeePassXC (native messaging). Firefox and
      # Chromium are set up system-wide, so the manifests are registered here,
      # not by KeePassXC itself (see Browser.UpdateBinaryPath below).
      programs.firefox.nativeMessagingHosts.packages = [ pkgs.keepassxc ];
      environment.etc."chromium/native-messaging-hosts/org.keepassxc.keepassxc_browser.json".source =
        "${pkgs.keepassxc}/etc/chromium/native-messaging-hosts/org.keepassxc.keepassxc_browser.json";

      home-manager.sharedModules = [
        (
          { config, ... }:
          {
            # Starts with the session and opens quietly on tag 10, so the browser
            # extension always finds it. Super+0 shows it (unlock, edit entries).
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
              Install.WantedBy = [ "graphical-session.target" ];
            };
            # Pinned tags (thinktop): tag 10 lives on one screen, so open it there.
            wayland.windowManager.mango.settings.window_rule = [
              (
                "tags:10,is_open_silent:1,app_id:^org.keepassxc.KeePassXC$"
                + lib.optionalString (tag10Monitor != null) ",monitor:${tag10Monitor}"
              )
            ];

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
                  LockDatabaseScreenLock = true; # lock with the screen (swayidle/Super+L)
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
  ];
}
