--- Public API: reading the groups the sidebar shows
local buffers = require('pile.buffers')
local groups = require('pile.buffers.groups')
local snapshot = require('pile.buffers.snapshot')
local window_colors = require('pile.window_colors')

local M = {}

--- One group per tab, then the unassigned group when it has buffers, as the sidebar orders them
--- @return table[] groups; see snapshot.group()
function M.get_groups()
  return vim.tbl_map(snapshot.group, groups.build(buffers.get_list()))
end

--- Color of a window's indicator
--- Colors are given out while the sidebar draws, so a window it has not drawn has none.
--- @param winid number
--- @return string|nil color From window_indicator.colors, such as "#E06C75"
function M.get_window_color(winid)
  return window_colors.get_color(winid)
end

return M
