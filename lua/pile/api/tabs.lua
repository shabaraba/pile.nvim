--- Public API: tab names for tablines
local tab_names = require('pile.tab_names')

local M = {}

-- The tabline is redrawn often and may be drawn before VimEnter; reading a tab name needs no setup
M.without_setup = { tab_label = true }

--- Name of a tab as the sidebar header shows it, for use in a tabline
--- @param tabnr number|nil Tab number; nil or 0 for the current tab
--- @return string The tab's name, "Tab N" when it has none, or "" for an invalid number
function M.tab_label(tabnr)
  local tab = (tabnr == nil or tabnr == 0) and vim.api.nvim_get_current_tabpage()
    or vim.api.nvim_list_tabpages()[tabnr]
  return tab and tab_names.label(tab) or ""
end

return M
