--- Public API: moving the current buffer within its group
local buffers = require('pile.buffers')
local groups = require('pile.buffers.groups')
local reorder = require('pile.features.reorder')
local sidebar = require('pile.windows.sidebar')

local M = {}

--- @param step number -1 moves up, 1 down
--- @return boolean moved
local function move_current(step)
  local buffer_list = buffers.get_list()
  local tab_buffers = groups.of_tab(buffer_list)
  local current_buf = buffers.get_current()

  for i, buffer in ipairs(tab_buffers) do
    if buffer.buf == current_buf then
      local tab = vim.api.nvim_get_current_tabpage()
      local moved = reorder.shift(buffer_list, tab, tab_buffers, i, step)
      if moved then
        sidebar.update()
      end
      return moved
    end
  end
  return false
end

--- @return boolean moved false at the top of the group or when the buffer is not in it
function M.move_buffer_up()
  return move_current(-1)
end

--- @return boolean moved false at the bottom of the group or when the buffer is not in it
function M.move_buffer_down()
  return move_current(1)
end

return M
