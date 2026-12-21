return {
  cmd = { "tinymist" },
  filetypes = { "typst" },
  root_markers = { "50 Marcel-Proust", ".git", "typst.toml" },   -- the folder holding the layouts marks the project root
  settings = {
    rootPath = os.getenv("TYPST_ROOT"),
    formatterMode = "typstyle",
    exportPdf = "never",
    semanticTokens = "disable",
  },
}
