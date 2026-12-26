# Shell, terminal and core command-line tools: zsh + starship, Ghostty, yazi,
# git and friends. Home Manager module, imported from hosts/user.nix.
{ config, pkgs, ... }:
{
  # Packages: fd, gh, typst (below) + zsh, starship, git, ripgrep, bat, eza,
  # zoxide, fzf, ghostty, yazi (programs.*)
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

  # Terminal: Ghostty (colours from Stylix). Super+T/G scroll; Mango leaves them free.
  programs.ghostty = {
    enable = true;
    settings = {
      window-padding-x = 6;
      window-padding-y = 6;
      mouse-hide-while-typing = true;
      font-family = "Terminal";
      keybind = [
        "super+t=scroll_page_lines:-1"
        "super+g=scroll_page_lines:1"
      ];
    };
  };

  # yazi: terminal file manager, converted from your old ~/.config/yazi.
  # Start it with `y`: when you quit, the shell stays in the folder you were in.
  # Colours come from Stylix. Packages: yazi + only for yazi: preview helpers
  programs.yazi = {
    enable = true;
    extraPackages = with pkgs; [
      ffmpegthumbnailer # video thumbnails
      poppler-utils # PDF previews
      _7zz # archive previews
      jq # JSON previews
      file # file type detection
      imagemagick # more image formats (HEIC, ...)
      resvg # SVG previews
    ];

    plugins = {
      no-status = pkgs.yaziPlugins.no-status; # hides the status bar (set up below)
    };

    initLua = ''
      require("zoxide"):setup { update_db = true }

      -- auto-layout (from josephschmitt/auto-layout.yazi, ported to yazi 26):
      -- 3 columns when wide, 2 when medium, 1 when narrow.
      local breakpoint_large, breakpoint_medium = 100, 50
      function Tab:layout()
        local r = rt.mgr.ratio
        local all = r[1] + r[2] + r[3]
        local w = self._area.w
        local c
        if w > breakpoint_large then
          c = { r[1], r[2], r[3] }
        elseif w > breakpoint_medium then
          c = { 0, r[2] + r[1], r[3] + r[1] }
        else
          c = { 0, all, 0 }
        end
        self._chunks = ui.Layout()
          :direction(ui.Layout.HORIZONTAL)
          :constraints({
            ui.Constraint.Ratio(c[1], all),
            ui.Constraint.Ratio(c[2], all),
            ui.Constraint.Ratio(c[3], all),
          })
          :split(self._area)
      end

      -- after auto-layout, since it wraps Tab:layout
      require("no-status"):setup()
    '';

    settings = {
      preview.wrap = "yes";
      mgr = {
        show_hidden = true;
        ratio = [ 4 4 4 ];
      };

      opener = {
        pdf = [ { run = "zathura %s"; desc = "zathura"; orphan = true; } ];
        text = [ { run = "nvim %s"; desc = "neovim"; block = true; } ];
        edit = [ { run = "nvim %s"; desc = "neovim"; block = true; } ];
        bulk-rename = [ { run = "nvim %s"; desc = "neovim"; block = true; } ];
        video = [ { run = "mpv %s"; desc = "mpv"; orphan = true; } ];
        audio = [ { run = "mpv %s"; desc = "mpv"; orphan = true; } ];
        image = [ { run = "swayimg %s"; desc = "swayimg"; orphan = true; } ];
        open = [ { run = "xdg-open %s"; desc = "Open"; } ];
        # code = [ { run = "idea %s"; desc = "intellij"; orphan = true; } ]; # IntelliJ isn't installed
      };

      open = {
        prepend_rules = [ { url = "bulk-rename.txt"; use = "bulk-rename"; } ];
        rules = [
          { mime = "application/pdf"; use = "pdf"; }
          { mime = "application/json"; use = "text"; }
          { mime = "video/*"; use = "video"; }
          { mime = "audio/*"; use = "audio"; }
          { mime = "image/*"; use = "image"; }
          { mime = "text/*"; use = "text"; }
          { url = "*.md"; use = "text"; }
          { url = "*"; use = "text"; }
        ];
      };
    };

    keymap.mgr.prepend_keymap = [
      # { on = [ "g" "f" ]; run = ''search_do --via=fd --args="-tf -d3"''; }
    ];
  };
}
