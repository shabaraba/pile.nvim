--- Pure moves of entries within a list; the results are new lists with `order` renumbered
local log = require('pile.log')

local M = {}

local function update_buffer_orders(buffer_list)
  for i, buf in ipairs(buffer_list) do
    buf.order = i - 1
  end
end

function M.is_valid_index(index, list_size)
  return index >= 1 and index <= list_size
end

local function is_valid_range(from_line, to_line, list_size)
  return from_line >= 1 and to_line <= list_size and from_line <= to_line
end

function M.move_buffer(from_index, to_index, buffer_list)
  if from_index == to_index then
    return buffer_list
  end

  local list_size = #buffer_list
  if not M.is_valid_index(from_index, list_size) then
    log.warn("Invalid from_index: " .. from_index)
    return buffer_list
  end
  if not M.is_valid_index(to_index, list_size) then
    log.warn("Invalid to_index: " .. to_index)
    return buffer_list
  end

  local reordered = vim.deepcopy(buffer_list)
  local item = table.remove(reordered, from_index)
  table.insert(reordered, to_index, item)
  update_buffer_orders(reordered)

  return reordered
end

function M.move_range(from_line, to_line, direction, buffer_list)
  local list_size = #buffer_list

  if not is_valid_range(from_line, to_line, list_size) then
    log.warn("Invalid range: " .. from_line .. " to " .. to_line)
    return buffer_list
  end

  local is_at_boundary = (direction == "down" and to_line >= list_size)
    or (direction == "up" and from_line <= 1)
  if is_at_boundary then
    return buffer_list
  end

  local reordered = vim.deepcopy(buffer_list)
  local selected_items = {}

  for i = to_line, from_line, -1 do
    table.insert(selected_items, 1, table.remove(reordered, i))
  end

  local range_size = to_line - from_line + 1
  local insert_pos
  if direction == "down" then
    insert_pos = to_line + 1 - range_size + 1
  else
    insert_pos = from_line - 1
  end

  for _, item in ipairs(selected_items) do
    table.insert(reordered, insert_pos, item)
    insert_pos = insert_pos + 1
  end

  update_buffer_orders(reordered)
  return reordered
end

return M
