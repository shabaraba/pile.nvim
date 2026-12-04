--- Notice tabs being opened, closed and moved, which changes the groups and their numbers
local events = require('pile.events')

local M = {}

local known = {}

--- Mark every tab whose position changed since the last check, and closed tabs
function M.check()
  local current = vim.api.nvim_list_tabpages()
  if vim.deep_equal(current, known) then
    return
  end
  for i = 1, math.max(#current, #known) do
    if current[i] ~= known[i] then
      if current[i] then
        events.mark_groups_dirty(current[i])
      end
      if known[i] then
        events.mark_groups_dirty(known[i])
      end
    end
  end
  known = current
end

events.on_flush(M.check)

--- @param group number Augroup the autocmds belong to
function M.setup(group)
  known = vim.api.nvim_list_tabpages()
  -- :tabmove has no event of its own; it is run from the command line or by tab_actions.move()
  vim.api.nvim_create_autocmd({ "TabNew", "TabClosed", "TabEnter", "CmdlineLeave" }, {
    group = group,
    callback = events.request_check,
  })
end

return M
