--- PileSessionChanged after a session operation that succeeded
local events = require('pile.events')
local session_store = require('pile.storage.session_store')

--- Fire the event when `ok`, and pass the operation's result on
--- @param action string "save", "restore" or "switch"
--- @param name string|nil Session name; nil for the current session
--- @return boolean ok
--- @return string|nil err
return function(action, name, ok, err)
  if not ok then
    return false, err
  end
  events.emit("PileSessionChanged", {
    name = name or session_store.get_current_session_name(),
    action = action,
  })
  return true
end
