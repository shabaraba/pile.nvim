--- Buffers and groups in the shape the public API hands out
--- Every call builds new tables, so callers may change them without touching pile's state.
local git_status = require('pile.git_status')
local tab_names = require('pile.tab_names')

local M = {}

--- @param entry table Entry from buffers.get_list() or a group's buffers
--- @return table {buf, path, display_name, alias, modified, git_status, window_ids}
function M.buffer(entry)
  local valid = vim.api.nvim_buf_is_valid(entry.buf)
  return {
    buf = entry.buf,
    path = entry.name,
    display_name = entry.alias or entry.filename,
    alias = entry.alias,
    modified = valid and vim.bo[entry.buf].modified or false,
    git_status = entry.name ~= '' and git_status.get(entry.name) or nil,
    window_ids = vim.list_slice(entry.window_ids or {}),
  }
end

--- @param group table Group from groups.build()
--- @return table {tab, tabnr, label, name, buffers}; tab, tabnr and name are nil for the unassigned group
function M.group(group)
  local tab = group.tab
  return {
    tab = tab,
    tabnr = tab and vim.api.nvim_tabpage_get_number(tab) or nil,
    label = group.label,
    name = tab and tab_names.get(tab) or nil,
    buffers = vim.tbl_map(M.buffer, group.buffers),
  }
end

return M
