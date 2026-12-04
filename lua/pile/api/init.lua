--- The public API, gathered from its parts; require("pile") re-exports it
--- A part lists the functions that must not initialize pile in its `without_setup` set.
local PARTS = {
  'sidebar',
  'buffers',
  'tabs',
  'groups',
  'group_create',
  'group_edit',
  'marks',
  'actions',
  'sessions',
}

local M = { functions = {}, without_setup = {} }

for _, part in ipairs(PARTS) do
  local module = require('pile.api.' .. part)
  for name, value in pairs(module) do
    if type(value) == 'function' then
      assert(M.functions[name] == nil, "pile.api: " .. name .. " is defined twice")
      M.functions[name] = value
    end
  end
  for name in pairs(module.without_setup or {}) do
    M.without_setup[name] = true
  end
end

return M
