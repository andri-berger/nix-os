# Shell + core command-line tools (plain CLI: no TUI, GUI or web). Home Manager
# module, imported from hosts/user.nix.
{ config, pkgs, ... }:
{
  # Packages: fd, gh, typst (below) + zsh, starship, git, ripgrep, bat, eza,
  # zoxide, fzf (programs.*)
  home.packages = with pkgs; [
    fd # fast find (also used by fzf below)
    gh # GitHub CLI (login for git push, see programs.git)
    typst # typesetting
  ];

  # Shell: zsh (your login shell, set in hosts/user.nix). fzf, zoxide, eza and
  # starship hook into it on their own.
  programs.zsh = {
    enable = true;
    dotDir = "${config.xdg.configHome}/zsh"; # keep ~ tidy: ~/.config/zsh
    autosuggestion.enable = true; # grey suggestion from history, accept with →
    syntaxHighlighting.enable = true; # commands turn red/green while typing
    autocd = true; # type a folder name to cd into it
    history = {
      size = 100000;
      ignoreAllDups = true; # keep only the newest copy of a command
      extended = true; # store timestamps
      # shared between open terminals and ignoring " "-prefixed commands: default
    };
    shellAliases = {
      # cat = "bat";
      vu = "wpctl set-volume -l 1 @DEFAULT_AUDIO_SINK@ 5%+"; # volume up
      vd = "wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%-"; # volume down
    };
  };

  # Prompt: starship (fast, shows git branch/status, exit code, durations).
  # Settings land in ~/.config/starship.toml; colours come from Stylix.
  programs.starship = {
    enable = true;
    settings = {
      add_newline = false;
      # Battery only when low (nothing on machines without one)
      battery.display = [
        {
          threshold = 15;
          style = "bold red";
        }
      ];
      # command_duration.min_time = 2000;
    };
  };

  # git: your identity + defaults. Writes ~/.config/git/config
  programs.git = {
    enable = true;
    settings = {
      user.name = "Andri Berger";
      user.email = "211067859+andri-berger@users.noreply.github.com"; # GitHub noreply (repo is public)
      init.defaultBranch = "main";
      pull.rebase = true;
      rebase.autoStash = true; # pull works with uncommitted changes
      # Passwords for github.com come from the GitHub CLI: after a one-time
      # `gh auth login`, git push just works. (Not programs.gh: it makes
      # ~/.config/gh read-only, and then gh can't save the login.)
      credential."https://github.com".helper = [
        ""
        "${pkgs.gh}/bin/gh auth git-credential"
      ];
    };
  };

  # ripgrep: fast grep (`rg`). Writes ~/.config/ripgrep/ripgreprc
  programs.ripgrep = {
    enable = true;
    arguments = [
      # "--smart-case"
      # "--hidden"
      # "--glob=!.git/*"
    ];
  };

  # bat: cat with syntax highlighting. Writes ~/.config/bat/config
  programs.bat = {
    enable = true;
    config = {
      wrap = "auto";
      paging = "never";
      color = "always";
      decorations = "always";
      italic-text = "always";
      style = "full";
    };
  };

  # eza: modern ls; also aliases ls/ll/la to eza
  programs.eza = {
    enable = true;
    git = true;
    icons = "auto";
    extraOptions = [
      # "--group-directories-first"
      # "--header"
    ];
  };

  # zoxide: `z <dir>` jumps to frequent folders
  programs.zoxide = {
    enable = true;
    options = [
      # "--cmd cd" # use `cd` instead of `z`
    ];
  };

  # Fuzzy finder: Ctrl-R history, Ctrl-T files, Alt-C directories.
  programs.fzf = {
    enable = true;
    defaultCommand = "fd --type f --hidden --exclude .git";
  };
}
