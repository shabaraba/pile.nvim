--- Tabs that sessions leave out, marked with the tab-local variable `pile_transient`
local M = {}

local VAR = 'pile_transient'

function M.mark_transient(tab)
  vim.api.nvim_tabpage_set_var(tab, VAR, true)
end

function M.is_transient(tab)
  local ok, value = pcall(vim.api.nvim_tabpage_get_var, tab, VAR)
  return ok and value == true
end

return M
