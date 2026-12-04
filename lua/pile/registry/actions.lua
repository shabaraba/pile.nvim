--- Sidebar actions other plugins register, and the user's overrides of their keys
local M = {}

local MODES = { n = true, x = true }

local actions = {}
local next_seq = 1

local function as_list(value)
  return type(value) == 'string' and { value } or value
end

local function valid_list(list, check)
  if type(list) ~= 'table' or #list == 0 then
    return false
  end
  for _, item in ipairs(list) do
    if not check(item) then
      return false
    end
  end
  return true
end

local function is_key(key)
  return type(key) == 'string' and key ~= ''
end

--- @param name string
--- @param def table {keys: string|string[], fn: fun(selection: table), desc?: string, modes?: string[]}
--- @return boolean ok
--- @return string|nil err
function M.register(name, def)
  if type(name) ~= 'string' or name == '' then
    return false, "an action needs a name"
  end
  if type(def) ~= 'table' or type(def.fn) ~= 'function' then
    return false, "an action needs a function `fn`"
  end
  local keys, modes = as_list(def.keys), def.modes or { 'n' }
  if not valid_list(keys, is_key) then
    return false, "`keys` must be a key or a list of keys"
  end
  if not valid_list(modes, function(mode) return MODES[mode] end) then
    return false, "`modes` must list \"n\" and/or \"x\""
  end
  actions[name] = { name = name, keys = keys, modes = modes, desc = def.desc, fn = def.fn, seq = next_seq }
  next_seq = next_seq + 1
  return true
end

--- @return boolean ok
--- @return string|nil err
function M.unregister(name)
  if not actions[name] then
    return false, "no action named '" .. tostring(name) .. "'"
  end
  actions[name] = nil
  return true
end

--- Actions to map, in the order they were registered, with the user's settings applied
--- @param settings table<string, table|false> `actions` option: false turns an action off, {keys} replaces its keys
--- @return table[] {name, keys, modes, desc, fn}
function M.resolved(settings)
  local list = {}
  for name, action in pairs(actions) do
    local setting = settings[name]
    if setting ~= false then
      local keys = type(setting) == 'table' and as_list(setting.keys) or nil
      table.insert(list, vim.tbl_extend('force', action, { keys = valid_list(keys, is_key) and keys or action.keys }))
    end
  end
  table.sort(list, function(a, b) return a.seq < b.seq end)
  return list
end

return M
