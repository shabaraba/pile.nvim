--- Coalesce bursts of sidebar update requests into one call
local uv = vim.uv or vim.loop

local M = {}

M.DEFAULT_DELAY_MS = 20

local timer = nil
local pending_delay = nil

--- Call `fn` once `delay` milliseconds pass without another request
--- A pending longer wait is not cut short by a later quick request.
--- @param delay number|nil Defaults to DEFAULT_DELAY_MS
function M.request(delay, fn)
  delay = delay or M.DEFAULT_DELAY_MS
  if pending_delay and pending_delay > delay then
    delay = pending_delay
  end
  pending_delay = delay

  if not timer then
    timer = uv.new_timer()
  end
  timer:stop()
  timer:start(delay, 0, vim.schedule_wrap(function()
    pending_delay = nil
    fn()
  end))
end

--- Forget the length of the pending wait, so the next request sets its own
function M.reset()
  pending_delay = nil
end

return M
