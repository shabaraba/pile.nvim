--- Functions that add right-aligned marks to the sidebar's buffer lines
--- Providers run in ascending priority, which places their marks left to right;
--- providers of equal priority keep the order they were registered in.
local M = {}

M.DEFAULT_PRIORITY = 50

local providers = {}
local next_seq = 1

--- @param name string
--- @param fn fun(buffer: table): table|nil Returns {text, hl} or nil
--- @param opts table|nil {priority?: number, builtin?: boolean}
--- @return boolean ok
--- @return string|nil err
function M.register(name, fn, opts)
  opts = opts or {}
  if type(name) ~= 'string' or name == '' then
    return false, "a mark provider needs a name"
  end
  if type(fn) ~= 'function' then
    return false, "a mark provider must be a function"
  end
  if opts.priority ~= nil and type(opts.priority) ~= 'number' then
    return false, "priority must be a number"
  end
  if providers[name] and providers[name].builtin and not opts.builtin then
    return false, "'" .. name .. "' is a built-in mark provider"
  end
  providers[name] = {
    name = name,
    fn = fn,
    priority = opts.priority or M.DEFAULT_PRIORITY,
    builtin = opts.builtin or false,
    seq = next_seq,
  }
  next_seq = next_seq + 1
  return true
end

--- @return boolean ok
--- @return string|nil err
function M.unregister(name)
  local provider = providers[name]
  if not provider then
    return false, "no mark provider named '" .. tostring(name) .. "'"
  end
  if provider.builtin then
    return false, "'" .. name .. "' is a built-in mark provider"
  end
  providers[name] = nil
  return true
end

--- @return table[] {name, fn, priority, builtin, seq}, in the order their marks appear
function M.list()
  local list = vim.tbl_values(providers)
  table.sort(list, function(a, b)
    if a.priority ~= b.priority then
      return a.priority < b.priority
    end
    return a.seq < b.seq
  end)
  return list
end

return M
