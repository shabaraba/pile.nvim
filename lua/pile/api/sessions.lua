--- Public API: reading, saving, restoring, creating, switching and deleting sessions
--- Nothing is printed; results come back as `ok, err`.
local announce = require('pile.features.session.announce')
local session = require('pile.features.session')

local M = {}

--- @return string Name of the current session of this project
function M.get_current_session()
  return session.get_current_session_name()
end

--- @return table[] {name, buffer_count, last_updated} for each session, by name
function M.list_sessions()
  local result = {}
  for _, name in ipairs(session.list_sessions()) do
    local info = session.get_session_info(name)
    if info then
      table.insert(result, {
        name = name,
        buffer_count = info.buffer_count,
        last_updated = info.last_updated,
      })
    end
  end
  return result
end

--- @param name string|nil Defaults to the current session
--- @return boolean ok
--- @return string|nil err
function M.save_session(name)
  return announce("save", name, session.save_current_buffers(name))
end

--- @param name string|nil Defaults to the current session
--- @return boolean ok
--- @return string|nil err
function M.restore_session(name)
  return announce("restore", name, session.restore_session(name))
end

--- Wrap `fn(name)` so that it refuses a missing or empty name
local function with_name(fn)
  return function(name)
    if type(name) ~= 'string' or name == '' then
      return false, "session name is required"
    end
    return fn(name)
  end
end

--- Save the current session, then restore `name` and make it current
M.switch_session = with_name(function(name)
  return announce("switch", name, session.switch_session(name))
end)

--- Save the current buffers as a new session; the current session stays current
M.create_session = with_name(function(name)
  return session.create_session(name, false)
end)

--- Delete a session other than the current one
M.delete_session = with_name(session.delete_session)

return M
