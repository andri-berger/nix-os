# Browsers and viewers for every host: Firefox (+ Vimium, uBlock Origin), Tor
# Browser, Claude Code (CLI); mpv, zathura, swayimg, wpaperd (via Home Manager).
{ lib, pkgs, ... }:
let
  # Bookmarks: a fixed folder on the bookmarks toolbar, in every profile. It sits
  # next to the bookmarks you add in Firefox itself and never touches those.
  # This repo is public, so these are too.
  bookmarks = [
    {
      name = "Literature";
      children = [
        {
          name = "Amazon";
          url = "https://amazon.de";
        }
        {
          name = "Archive";
          url = "https://archive.org";
        }
        {
          name = "Booklooker";
          url = "https://booklooker.de";
        }
        {
          name = "DWDS";
          url = "https://dwds.de";
        }
        {
          name = "Github";
          url = "https://github.com/andri-berger";
        }
        {
          name = "Perlentaucher";
          url = "https://perlentaucher.de";
        }
        {
          name = "Wikipedia";
          url = "https://wikipedia.de";
        }
        {
          name = "Zvab";
          url = "https://zvab.de";
        }
        {
          name = "Search Nixos";
          url = "https://search.nixos.org";
        }
        {
          name = "Manual Nixos";
          url = "https://nixos.org";
        }
       ];
    }
  ];

  # Profile 1: the one Firefox always had. Its settings only apply once
  # profile1Dir is filled in: about:support, "Profile Directory", without
  # /home/<you>/, e.g. ".config/mozilla/firefox/ab12cd34.default"
  profile1Dir = null;
  profile1Settings = {
  };

  # Profile 2: `firefox-profile2`
  profile2Dir = ".local/share/firefox-profile2";
  profile2Settings = {
  };

  firefox-profile2 = pkgs.writeShellScriptBin "firefox-profile2" ''
    exec firefox --profile "$HOME/${profile2Dir}" "$@"
  '';

  # Firefox reads user.js in the profile folder at every start.
  userJs = settings: {
    text = lib.concatStrings (
      lib.mapAttrsToList (name: value: ''
        user_pref(${builtins.toJSON name}, ${builtins.toJSON value});
      '') settings
    );
  };
in
{
  environment.systemPackages = with pkgs; [
    tor-browser
    claude-code
    firefox-profile2
  ];

  # Unfree packages allowed by name (everything else stays free-only).
  nixpkgs.config.allowUnfreePredicate =
    pkg:
    builtins.elem (lib.getName pkg) [
      "claude-code"
    ];

  programs.firefox = {
    enable = true;
    policies = {
      DisableTelemetry = true;
      DisableFirefoxStudies = true;
      DisablePocket = true;
      ManagedBookmarks = [ { toplevel_name = "Bookmarks"; } ] ++ bookmarks;
      ExtensionSettings = {
# addon/internet_archive_downloader
        "{d7742d87-e61d-4b78-b8a1-b469842139fa}" = {
          installation_mode = "force_installed";
          install_url = "https://addons.mozilla.org/firefox/downloads/latest/vimium-ff/latest.xpi";
        };
        "uBlock0@raymondhill.net" = {
          installation_mode = "force_installed";
          install_url = "https://addons.mozilla.org/firefox/downloads/latest/ublock-origin/latest.xpi";
        };
      };
    };
  };

  warnings = lib.optional (
    profile1Dir == null && profile1Settings != { }
  ) "modules/browsers.nix: profile1Settings has no effect until profile1Dir is set.";

  home-manager.sharedModules = [
    {
      home.file = {
        "${profile2Dir}/user.js" = userJs profile2Settings;
      }
      // lib.optionalAttrs (profile1Dir != null) {
        "${profile1Dir}/user.js" = userJs profile1Settings;
      };
    }

    {
      programs.mpv = {
        enable = true;
        config = {
          osc = "no";
          osd-bar = "no";
          force-window = "immediate";
          osd-level = 0;
        };
      };

      programs.zathura = {
        enable = true;
        options = {
          selection-clipboard = "clipboard";
          adjust-open = "best-fit";
          font = "monospace 12";
          recolor = false;
          scroll-step = 50;
          zoom-step = 10;
          window-title-basename = true;
        };
      };

      programs.swayimg = {
        enable = true;
        initLua = ''
          swayimg.decoration = false
          swayimg.text.visible = false
          swayimg.viewer.on_key("q", function() swayimg.exit() end)
          swayimg.gallery.on_key("q", function() swayimg.exit() end)
        '';
      };

      services.wpaperd = {
        enable = true;
        settings = {
          default = {
            path = "/home/andriberger-3/00 Asset/";
            mode = "center";
            duration = "60s";
            sorting = "random";
            transition-time = 200;
            group = 1;
          };
        };
      };
    }
  ];
}
