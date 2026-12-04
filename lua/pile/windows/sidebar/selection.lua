--- What the cursor line or the visual selection of the sidebar points at
local globals = require 'pile.globals'
local snapshot = require 'pile.buffers.snapshot'
local wins = require 'pile.windows.sidebar.wins'

local M = {}

local VISUAL_MODES = { v = true, V = true, ['\22'] = true }

local function selected_lines()
  if VISUAL_MODES[vim.fn.mode()] then
    local from, to = vim.fn.getpos('v')[2], vim.fn.getpos('.')[2]
    return math.min(from, to), math.max(from, to)
  end
  local line = vim.api.nvim_win_get_cursor(0)[1]
  return line, line
end

--- @param sidebar table Sidebar module providing get_rows()
--- @return table|nil {buffers, group}; nil outside the sidebar buffer (also while editing paths)
---   A header line stands for all buffers of its group; `group` is set when exactly one header is selected.
function M.get(sidebar)
  local win = vim.api.nvim_get_current_win()
  if not wins.is_sidebar(win) or vim.api.nvim_win_get_buf(win) ~= globals.sidebar_buf then
    return nil
  end

  local from, to = selected_lines()
  local result, seen, headers = { buffers = {} }, {}, {}
  local function add(buffer)
    if not seen[buffer.buf] then
      seen[buffer.buf] = true
      table.insert(result.buffers, snapshot.buffer(buffer))
    end
  end
  for _, row in ipairs(vim.list_slice(sidebar.get_rows(), from, to)) do
    if row.buffer then
      add(row.buffer)
    else
      table.insert(headers, row.group)
      for _, buffer in ipairs(row.group.buffers) do
        add(buffer)
      end
    end
  end
  if #headers == 1 then
    result.group = snapshot.group(headers[1])
  end
  return result
end

return M
