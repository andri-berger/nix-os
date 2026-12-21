return {
  "ibhagwan/fzf-lua",
  -- optional for icon support
  dependencies = { "nvim-tree/nvim-web-devicons" },
  -- or if using mini.icons/mini.nvim
  -- dependencies = { "nvim-mini/mini.icons" },
  ---@module "fzf-lua"
  ---@type fzf-lua.Config|{}
  ---@diagnostic disable: missing-fields
    keys = {
    { "<leader>ff", "<cmd>FzfLua files<cr>",     desc = "Find files" },
    { "<leader>fg", "<cmd>FzfLua live_grep<cr>", desc = "Live grep" },
    { "<leader>fb", "<cmd>FzfLua buffers<cr>",   desc = "Buffers" },
    { "<leader>fh", "<cmd>FzfLua helptags<cr>",  desc = "Help" },
    { "<leader>fr", "<cmd>FzfLua oldfiles<cr>",  desc = "Recent files" },
    { "<leader>fR", "<cmd>FzfLua resume<cr>",    desc = "Resume picker" },
  },
  opts = {
    previewers = {
      builtin = {
        extensions = {
          ["png"]  = { "chafa", "{file}" },
          ["jpg"]  = { "chafa", "{file}" },
          ["jpeg"] = { "chafa", "{file}" },
          ["webp"] = { "chafa", "{file}" },
          ["pdf"]  = { "pdf-preview", "{file}" },
        },
      },
    },
  }
  ---@diagnostic enable: missing-fields
}
