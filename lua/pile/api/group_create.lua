--- Public API: creating a named group, which is a new tab
local input = require('pile.api.group_input')
local membership = require('pile.buffers.membership')
local sidebar = require('pile.windows.sidebar')
local tab_flags = require('pile.tab_flags')
local tab_names = require('pile.tab_names')

local M = {}

--- Open a last tab showing the first buffer, without the empty buffer :tabnew makes
local function open_tab(first_buf)
  vim.cmd('$tabnew')
  if first_buf then
    local placeholder = vim.api.nvim_get_current_buf()
    vim.bo[placeholder].bufhidden = 'wipe'
    vim.api.nvim_win_set_buf(0, first_buf)
  end
  return vim.api.nvim_get_current_tabpage()
end

--- Create a tab named `opts.name` whose group holds the given buffers in this order
--- @param opts table {name: string, paths?: string[], bufs?: number[], focus?: boolean, persist?: boolean}
---   focus = false stays on the current tab; persist = false leaves the tab out of sessions
--- @return number|nil tab
--- @return string|nil err
function M.create_group(opts)
  if type(opts) ~= 'table' or not tab_names.normalize(opts.name) then
    return nil, "a group needs a name"
  end
  local bufs, err = input.group_buffers(opts)
  if not bufs then
    return nil, err
  end

  local previous = vim.api.nvim_get_current_tabpage()
  local tab
  local ok, failure = pcall(membership.quietly, function()
    tab = open_tab(bufs[1])
    membership.reset(tab, bufs)
    tab_names.set(tab, opts.name)
    if opts.persist == false then
      tab_flags.mark_transient(tab)
    end
    if opts.focus == false then
      vim.api.nvim_set_current_tabpage(previous)
    end
  end)
  if not ok then
    return nil, "could not create the group: " .. tostring(failure)
  end
  sidebar.update()
  return tab
end

return M
