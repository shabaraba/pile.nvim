--- Tab names, kept in the tab-local variable `pile_name` so that tablines can show them
local events = require('pile.events')

local M = {}

local VAR = 'pile_name'

--- @return string|nil One line with no surrounding whitespace; nil for anything else or ''
function M.normalize(name)
  if type(name) ~= 'string' then
    return nil
  end
  name = vim.trim((name:gsub('%s+', ' ')))
  return name ~= '' and name or nil
end

--- @return string|nil The name, normalized whatever others stored in the variable
function M.get(tab)
  local ok, name = pcall(vim.api.nvim_tabpage_get_var, tab, VAR)
  return ok and M.normalize(name) or nil
end

--- @param name string|nil nil, '' or only whitespace removes the name
function M.set(tab, name)
  local normalized = M.normalize(name)
  if M.get(tab) ~= normalized then
    events.mark_groups_dirty(tab)
  end
  if normalized then
    vim.api.nvim_tabpage_set_var(tab, VAR, normalized)
  else
    pcall(vim.api.nvim_tabpage_del_var, tab, VAR)
  end
end

--- Name of the tab, or "Tab N" when it has none
function M.label(tab)
  return M.get(tab) or M.default_label(tab)
end

function M.default_label(tab)
  return 'Tab ' .. vim.api.nvim_tabpage_get_number(tab)
end

return M
