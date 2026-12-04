--- Public API: the sidebar selection, and actions on it mapped to sidebar keys
local action_keymaps = require('pile.windows.sidebar.action_keymaps')
local registry = require('pile.registry.actions')
local selection = require('pile.windows.sidebar.selection')
local sidebar = require('pile.windows.sidebar')

local M = {}

-- Other plugins register actions while they load, before the user's setup(); the selection exists
-- only in an open sidebar
M.without_setup = { get_selection = true, register_action = true, unregister_action = true }

--- What the sidebar's cursor line or visual selection points at
--- @return table|nil {buffers, group}; nil when the current window is not the sidebar
function M.get_selection()
  return selection.get(sidebar)
end

--- Map `def.keys` in the sidebar to call `def.fn(selection)`
--- @param name string Replaces an earlier action of this name; the `actions` option refers to it
--- @param def table {keys: string|string[], fn: fun(selection: table), desc?: string, modes?: ("n"|"x")[]}
--- @return boolean ok
--- @return string|nil err
function M.register_action(name, def)
  local ok, err = registry.register(name, def)
  if ok then
    action_keymaps.reapply()
  end
  return ok, err
end

--- @return boolean ok
--- @return string|nil err
function M.unregister_action(name)
  local ok, err = registry.unregister(name)
  if ok then
    action_keymaps.reapply()
  end
  return ok, err
end

return M
