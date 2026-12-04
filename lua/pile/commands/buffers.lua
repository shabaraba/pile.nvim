--- Buffer list commands: moving, sorting and pruning display names
local M = {}

local function move(direction)
  local pile = require('pile')
  local move_buffer = direction == "up" and pile.move_buffer_up or pile.move_buffer_down
  local moved = move_buffer()
  print((moved and "Buffer moved " or "Cannot move buffer ") .. direction)
end

function M.move_buffer_up()
  move("up")
end

function M.move_buffer_down()
  move("down")
end

function M.sort_buffers(opts)
  local reorder = require('pile.features.reorder')
  if not reorder.is_enabled() then
    print("PileSort requires session.preserve_order = true")
    return
  end

  local sort = require('pile.features.sort')
  local sorted = sort.sort(require('pile.buffers').get_list(), opts.args, opts.bang)
  if not sorted then
    print("Unknown sort key: " .. opts.args .. " (" .. table.concat(sort.KEYS, ", ") .. ")")
    return
  end
  reorder.save_buffer_order(sorted)
  -- Every tab group follows the sorted list again
  require('pile.buffers.membership').clear_orders()
  require('pile.windows.sidebar').update()
  print("Sorted buffers by " .. opts.args .. (opts.bang and " (reversed)" or ""))
end

function M.prune_aliases()
  local count = require('pile.features.aliases').prune()
  require('pile.windows.sidebar').update()
  print("Removed " .. count .. " display name(s) of missing files")
end

return M
