--- Public API: the sidebar and moving between buffers
local buffers = require('pile.buffers')
local sidebar = require('pile.windows.sidebar')

local M = {}

function M.toggle_sidebar()
  sidebar.toggle()
end

--- Go to the next buffer of the current tab's group
function M.switch_to_next_buffer()
  buffers.next()
end

--- Go to the previous buffer of the current tab's group
function M.switch_to_prev_buffer()
  buffers.prev()
end

return M
