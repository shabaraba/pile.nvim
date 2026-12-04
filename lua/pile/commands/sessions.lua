--- :Pile*Session commands: call the public API and report the result
local M = {}

local function pile()
  return require('pile')
end

--- @param opts table Command arguments; an empty `args` means none
local function name_of(opts)
  return opts and opts.args ~= "" and opts.args or nil
end

local function report(ok, err, success, failure)
  print(ok and success or (failure .. ": " .. err))
end

function M.save_session(opts)
  local name = name_of(opts)
  local ok, err = pile().save_session(name)
  report(ok, err, "Session saved: " .. (name or pile().get_current_session()), "Failed to save session")
end

function M.restore_session(opts)
  local name = name_of(opts)
  local ok, err = pile().restore_session(name)
  report(ok, err, "Session restored: " .. (name or pile().get_current_session()), "Failed to restore session")
end

--- Handler of a command that takes a required session name
local function named(api_name, success, failure)
  return function(opts)
    local ok, err = pile()[api_name](opts.args)
    report(ok, err, success .. opts.args, failure)
  end
end

M.create_session = named("create_session", "Session created: ", "Failed to create session")
M.switch_session = named("switch_session", "Switched to session: ", "Failed to switch session")
M.delete_session = named("delete_session", "Session deleted: ", "Failed to delete session")

function M.list_sessions()
  local sessions = pile().list_sessions()
  local current = pile().get_current_session()

  print("=== Pile Sessions ===")
  if #sessions == 0 then
    print("No sessions found")
    return
  end
  for _, info in ipairs(sessions) do
    local marker = (info.name == current) and "*" or " "
    print(string.format("%s %s (%d buffers, updated: %s)",
      marker, info.name, info.buffer_count,
      os.date("%Y-%m-%d %H:%M", info.last_updated)))
  end
end

return M
