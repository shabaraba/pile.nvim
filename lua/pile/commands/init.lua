--- Handlers of the :Pile* user commands (plugin/pile.lua); they print the outcome
--- Each handler initializes pile first, as the public functions do.
local M = {}

local function pile()
  return require('pile')
end

function M.toggle_sidebar()
  pile().toggle_sidebar()
end

function M.switch_to_next_buffer()
  pile().switch_to_next_buffer()
end

function M.switch_to_prev_buffer()
  pile().switch_to_prev_buffer()
end

for _, part in ipairs({ 'sessions', 'buffers' }) do
  for name, handler in pairs(require('pile.commands.' .. part)) do
    M[name] = handler
  end
end

for name, handler in pairs(M) do
  M[name] = function(...)
    pile().ensure_initialized()
    return handler(...)
  end
end

return M
