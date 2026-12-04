local session_store = require('pile.storage.session_store')
local config = require('pile.config')
local events = require('pile.events')
local groups = require('pile.buffers.groups')
local membership = require('pile.buffers.membership')
local list_moves = require('pile.features.list_moves')

local M = {}

local DEFAULT_ORDER = 999999

local function build_path_to_order_map(buffers)
  local map = {}
  for _, buf_data in ipairs(buffers) do
    map[buf_data.path] = buf_data.order
  end
  return map
end

function M.get_buffer_order(buf)
  local session = session_store.get_current_session()
  if not session or not session.buffers then
    return nil
  end

  local buf_path = vim.api.nvim_buf_get_name(buf)
  for _, buf_data in ipairs(session.buffers) do
    if buf_data.path == buf_path then
      return buf_data.order
    end
  end

  return nil
end

function M.sort_buffers_by_session_order(buffer_list)
  local session = session_store.get_current_session()
  if not session or not session.buffers then
    return buffer_list
  end

  local path_to_order = build_path_to_order_map(session.buffers)
  local sorted = vim.deepcopy(buffer_list)

  table.sort(sorted, function(a, b)
    local order_a = path_to_order[a.name] or DEFAULT_ORDER
    local order_b = path_to_order[b.name] or DEFAULT_ORDER

    if order_a == order_b then
      return a.buf < b.buf
    end
    return order_a < order_b
  end)

  return sorted
end

--- The list in the stored order when session.preserve_order is on, else as given
function M.in_stored_order(buffer_list)
  if M.is_enabled() then
    return M.sort_buffers_by_session_order(buffer_list)
  end
  return buffer_list
end

--- Move one buffer of a group up or down by `step` and persist the new order
--- @param buffer_list table[] Whole list, in stored order
--- @param tab number|nil Tab of the group; nil for the unassigned group
--- @param group_buffers table[] Buffers of the group the move happens in
--- @return boolean moved false when the move would leave the group
function M.shift(buffer_list, tab, group_buffers, index, step)
  local target = index + step
  local size = #group_buffers
  if not list_moves.is_valid_index(index, size) or not list_moves.is_valid_index(target, size) then
    return false
  end
  M.save_group_order(buffer_list, tab, group_buffers, list_moves.move_buffer(index, target, group_buffers))
  return true
end

local function bufs_of(group_buffers)
  return vim.tbl_map(function(buffer) return buffer.buf end, group_buffers)
end

--- Persist a new order of one group's buffers
--- A tab's group keeps it as the tab's own order. The stored list takes it as
--- well (see groups.merge_order()), so every other tab first fixes its current
--- order to stay as it is.
--- @param tab number|nil Tab of the group; nil for the unassigned group
function M.save_group_order(buffer_list, tab, old_group, new_group)
  if M.is_enabled() then
    for _, other in ipairs(vim.api.nvim_list_tabpages()) do
      if other ~= tab then
        membership.set_order(other, bufs_of(groups.of_tab(buffer_list, other)))
      end
    end
    if tab then
      membership.set_order(tab, bufs_of(new_group))
    end
  end
  return M.save_buffer_order(groups.merge_order(buffer_list, old_group, new_group))
end

--- Whether the sidebar follows the saved manual order (session.preserve_order)
function M.is_enabled()
  return config.session and config.session.preserve_order or false
end

function M.save_buffer_order(buffer_list)
  local session_name = session_store.get_current_session_name()
  local buffers = {}

  for i, buf in ipairs(buffer_list) do
    table.insert(buffers, {
      path = buf.name,
      order = i - 1
    })
  end

  -- Groups follow the stored list for members without an order of their tab's own
  if M.is_enabled() then
    events.mark_groups_dirty()
  end
  return session_store.save_buffers(session_name, buffers)
end

return M
