# Browsers for every host: Firefox, Chromium, Tor Browser (+ Vimium in both),
# plus Claude Code (CLI).
{ lib, pkgs, ... }:
{
  # Packages: tor-browser, chromium, claude-code (below) + firefox (programs.firefox)
  environment.systemPackages = with pkgs; [
    tor-browser # no NixOS module exists for it, so just the package
    chromium # for Google Chrome use `google-chrome` (unfree, add it to the list below)
    claude-code # Claude Code CLI: run `claude` in a project folder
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
      ExtensionSettings = {
# addon/internet_archive_downloader
# Vimium
        "{d7742d87-e61d-4b78-b8a1-b469842139fa}" = {
          installation_mode = "force_installed";
          install_url = "https://addons.mozilla.org/firefox/downloads/latest/vimium-ff/latest.xpi";
        };
      };
    };
  };

  # Chromium: install extensions via policy (IDs from the Chrome Web Store)
  programs.chromium = {
    enable = true;
    extensions = [
      "dbepggeogbaibhgnhhndojpepiihcmeb" # Vimium
    ];
  };
}
