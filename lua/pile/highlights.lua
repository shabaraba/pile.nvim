--- Highlight groups of the sidebar; links are defaults that colorschemes may override
local config = require("pile.config")

local M = {}

function M.setup()
  vim.api.nvim_set_hl(0, "SidebarCurrentBuffer", {
    bg = config.buffer.highlight.current.bg,
    fg = config.buffer.highlight.current.fg,
  })
  vim.api.nvim_set_hl(0, "SelectedWindow", {
    bg = "Red",
    fg = "White",
  })
  vim.api.nvim_set_hl(0, "PileAlias", { link = "Special", default = true })
  vim.api.nvim_set_hl(0, "PileTabHeader", { link = "Title", default = true })
  vim.api.nvim_set_hl(0, "PileTabSeparator", { link = "WinSeparator", default = true })
  vim.api.nvim_set_hl(0, "PileModified", { link = "WarningMsg", default = true })
  vim.api.nvim_set_hl(0, "PileGitModified", { link = "Changed", default = true })
  vim.api.nvim_set_hl(0, "PileGitAdded", { link = "Added", default = true })
  vim.api.nvim_set_hl(0, "PileGitDeleted", { link = "Removed", default = true })
  vim.api.nvim_set_hl(0, "PileGitUntracked", { link = "Comment", default = true })
end

return M
