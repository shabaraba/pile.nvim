--- Right-aligned marks of a buffer line, from the mark providers (see registry/mark_providers)
local log = require 'pile.log'
local registry = require 'pile.registry.mark_providers'
local snapshot = require 'pile.buffers.snapshot'

require 'pile.windows.sidebar.builtin_marks'

local M = {}

-- Providers whose failure was already shown; each is shown once until it is registered again
local reported = {}

local function report(provider, message)
  log.error("mark provider '" .. provider.name .. "': " .. message)
  if reported[provider.name] ~= provider.seq then
    reported[provider.name] = provider.seq
    vim.notify("pile: mark provider '" .. provider.name .. "' failed: " .. message, vim.log.levels.ERROR)
  end
end

--- @return table|nil chunk virt_text chunk, or nil when the provider shows nothing or fails
local function run(provider, buffer)
  local ok, mark = pcall(provider.fn, provider.builtin and buffer or vim.deepcopy(buffer))
  if not ok then
    report(provider, tostring(mark))
    return nil
  end
  if mark == nil then
    return nil
  end
  if type(mark) ~= 'table' or type(mark.text) ~= 'string' or (mark.hl ~= nil and type(mark.hl) ~= 'string') then
    report(provider, "expected nil or { text = string, hl = string|nil }, got " .. vim.inspect(mark))
    return nil
  end
  if mark.text == '' then
    return nil
  end
  return { mark.text, mark.hl or "Normal" }
end

--- Build the right-aligned marks for a line, separated by spaces
--- @param buffer table Entry from buffers.get_list()
--- @return table virt_text
function M.build(buffer)
  local public = snapshot.buffer(buffer)
  local virt_text = {}
  for _, provider in ipairs(registry.list()) do
    local chunk = run(provider, public)
    if chunk then
      if #virt_text > 0 then
        table.insert(virt_text, { " ", "Normal" })
      end
      table.insert(virt_text, chunk)
    end
  end
  return virt_text
end

return M
