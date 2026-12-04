--- Public API: reading the groups the sidebar shows
local buffers = require('pile.buffers')
local groups = require('pile.buffers.groups')
local snapshot = require('pile.buffers.snapshot')
local tab_names = require('pile.tab_names')
local window_colors = require('pile.window_colors')

local M = {}

--- One group per tab, then the unassigned group when it has buffers, as the sidebar orders them
--- @return table[] groups; see snapshot.group()
function M.get_groups()
  return vim.tbl_map(snapshot.group, groups.build(buffers.get_list()))
end

--- The tab whose group has this name, to update a group instead of creating it again
--- Names compare as the sidebar shows them; "Tab N" labels of unnamed tabs never match.
--- @param name string
--- @return number|nil tab The first such tab
function M.find_group(name)
  name = tab_names.normalize(name)
  if not name then
    return nil
  end
  for _, tab in ipairs(vim.api.nvim_list_tabpages()) do
    if tab_names.get(tab) == name then
      return tab
    end
  end
  return nil
end

--- Color of a window's indicator
--- Colors are given out while the sidebar draws, so a window it has not drawn has none.
--- @param winid number
--- @return string|nil color From window_indicator.colors, such as "#E06C75"
function M.get_window_color(winid)
  return window_colors.get_color(winid)
end

return M
