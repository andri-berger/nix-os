return {
  "trkwyk/scrollfix.nvim",
  enabled = true,
  opts = {
    scrollfix = 66, -- percentage of the window height to lock the cursor, default to 50
    -- set scrolloff to 50 and fixeof to false is essentially scrolloff=999
    fixeof = true, -- fix cursor still and leave spaces under when near EOF, default to true
    scrollinfo = false, -- show info when scrollfix is applied, default to false
    -- for LazyVim users: if you want to disable this plugin for LazyVim dashboard, use this
  }
}
