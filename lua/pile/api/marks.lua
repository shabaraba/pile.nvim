--- Public API: marks that other plugins add to the sidebar's buffer lines
local registry = require('pile.registry.mark_providers')
local sidebar = require('pile.windows.sidebar')

local M = {}

-- Other plugins register marks while they load, before the user's setup(); registries need none
M.without_setup = { register_mark_provider = true, unregister_mark_provider = true, refresh = true }

--- Add a mark to buffer lines; `fn(buffer)` returns {text, hl} or nil for each line
--- @param name string Replaces an earlier provider of this name
--- @param fn fun(buffer: table): table|nil `buffer` has the shape of get_groups() buffers
--- @param opts table|nil {priority?: number} Lower is further left; git is 100, modified 200, default 50
--- @return boolean ok
--- @return string|nil err
function M.register_mark_provider(name, fn, opts)
  local ok, err = registry.register(name, fn, { priority = opts and opts.priority })
  if ok then
    sidebar.schedule_update()
  end
  return ok, err
end

--- @return boolean ok
--- @return string|nil err
function M.unregister_mark_provider(name)
  local ok, err = registry.unregister(name)
  if ok then
    sidebar.schedule_update()
  end
  return ok, err
end

--- Redraw the sidebar soon, asking providers again; calls in quick succession redraw once
function M.refresh()
  sidebar.schedule_update()
end

return M
