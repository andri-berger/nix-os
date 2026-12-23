# Neovim, converted from your old ~/.config/nvim. Home Manager module, imported
# from hosts/user.nix. Your Lua lives unchanged in ./nvim (lua/, lsp/, init.lua);
# lazy.nvim still loads the plugins (keys, events, opts), but Nix provides them,
# so nothing is downloaded at runtime. Colours come from Stylix.
{ config, pkgs, ... }:
let
  vp = pkgs.vimPlugins;

  # scrollfix.nvim is not in nixpkgs: pinned to the revision you used.
  scrollfix-nvim = pkgs.vimUtils.buildVimPlugin {
    pname = "scrollfix.nvim";
    version = "0-unstable-57ebbfe";
    src = pkgs.fetchFromGitHub {
      owner = "trkwyk";
      repo = "scrollfix.nvim";
      rev = "57ebbfe28052586758e05a5dfde14a9cf81873c7";
      hash = "sha256-Fyxy/k83ckrKcYTW/E1Ukbqtx+5y8bFOeLm4cdBFpZA=";
    };
  };

  # `pdf-preview <file>`: first page of a PDF as a picture in the terminal,
  # used by fzf-lua's previewer (lua/plugins/fzf-lua.lua), like chafa for images.
  pdf-preview = pkgs.writeShellApplication {
    name = "pdf-preview";
    runtimeInputs = with pkgs; [ poppler-utils chafa ];
    text = ''
      size=()
      if [ -n "''${FZF_PREVIEW_COLUMNS:-}" ]; then
        size=(--size "''${FZF_PREVIEW_COLUMNS}x''${FZF_PREVIEW_LINES:-40}")
      fi
      pdftoppm -png -r 100 -f 1 -l 1 -singlefile "$1" | chafa "''${size[@]}" -
    '';
  };

  # The folder lazy.nvim loads from: one entry per plugin, named like the repo
  # in the specs under ./nvim/lua/plugins (e.g. "folke/flash.nvim" -> flash.nvim).
  lazyPlugins = pkgs.linkFarm "lazy-plugins" {
    "auto-save.nvim" = vp.auto-save-nvim;
    "flash.nvim" = vp.flash-nvim;
    "fzf-lua" = vp.fzf-lua;
    "nvim-web-devicons" = vp.nvim-web-devicons;
    "plenary.nvim" = vp.plenary-nvim;
    "remember.nvim" = vp.remember-nvim;
    "scrollfix.nvim" = scrollfix-nvim;
    "snacks.nvim" = vp.snacks-nvim;
    "typst-preview.nvim" = vp.typst-preview-nvim; # already wired to tinymist + websocat
    "yazi.nvim" = vp.yazi-nvim;
  };
in
{
  # Packages: neovim, the plugins above + only for Neovim: tinymist, chafa,
  # pdf-preview, pgrep, jq (and mmsg from Mango for closing the preview window)
  programs.neovim = {
    enable = true;
    defaultEditor = true; # EDITOR=nvim
    extraPackages = with pkgs; [
      tinymist # Typst language server + preview
      chafa # image previews in fzf-lua
      pdf-preview # PDF previews in fzf-lua (above)
      procps # pgrep (options.lua: is another Neovim's preview running?)
      jq # options.lua: close the preview window on Mango
    ];

    plugins = [
      # Typst syntax highlighting with treesitter (parser + queries)
      (vp.nvim-treesitter.withPlugins (p: [ p.typst ]))
    ];

    initLua = ''
      vim.g.nix_lazy_nvim = "${vp.lazy-nvim}"
      vim.g.nix_lazy_plugins = "${lazyPlugins}"
      vim.o.background = "${config.stylix.polarity}" -- light/dark, from modules/theme.nix
      vim.api.nvim_create_autocmd("FileType", {
        pattern = "typst",
        callback = function() pcall(vim.treesitter.start) end,
      })

      ${builtins.readFile ./nvim/init.lua}
    '';
  };

  xdg.configFile = {
    "nvim/lua".source = ./nvim/lua;
    "nvim/lsp".source = ./nvim/lsp;
    # Firefox window for the Typst preview (used by lua/plugins/preview.lua)
    "preview/open" = {
      source = ./nvim/preview/open;
      executable = true;
    };
    "preview/user.js".source = ./nvim/preview/user.js;
    "preview/chrome".source = ./nvim/preview/chrome;
  };
}
