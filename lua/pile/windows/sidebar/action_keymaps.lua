--- Keymaps of registered actions (registry/actions) in the sidebar buffer
--- A key the sidebar already maps keeps its built-in meaning; the action's key is skipped with a warning.
local config = require 'pile.config'
local log = require 'pile.log'
local registry = require 'pile.registry.actions'
local selection = require 'pile.windows.sidebar.selection'

local M = {}

-- Keymaps this module set, per buffer: { [buf] = { {mode, lhs}, ... } }
local mapped = {}
local warned = {}

local function normalize(lhs)
  return vim.fn.keytrans(vim.api.nvim_replace_termcodes(lhs, true, true, true))
end

local function warn_once(action, mode, key)
  local id = table.concat({ action.name, mode, key }, '\0')
  if not warned[id] then
    warned[id] = true
    vim.notify(string.format("pile: key %s (mode %s) of action '%s' is already used in the sidebar; skipped",
      key, mode, action.name), vim.log.levels.WARN)
  end
end

local function callback(sidebar, action, mode)
  return function()
    if require('pile.windows.sidebar.edit_mode').is_editing() or sidebar._suspended then
      return
    end
    local current = selection.get(sidebar)
    -- Leave visual mode now, so that prompts the action opens get the keys typed next
    if mode == 'x' then
      vim.api.nvim_feedkeys(vim.api.nvim_replace_termcodes("<Esc>", true, false, true), "nx", false)
    end
    if not current then
      return
    end
    local ok, err = pcall(action.fn, current)
    if not ok then
      log.error("action '" .. action.name .. "': " .. tostring(err))
      vim.notify("pile: action '" .. action.name .. "' failed: " .. tostring(err), vim.log.levels.ERROR)
    end
  end
end

local function taken_keys(buf, mode)
  local taken = {}
  for _, map in ipairs(vim.api.nvim_buf_get_keymap(buf, mode)) do
    taken[normalize(map.lhs)] = true
  end
  return taken
end

--- Map the registered actions in the sidebar buffer, replacing what an earlier call mapped
--- @param buf number Sidebar buffer
--- @param sidebar table Sidebar module
function M.apply(buf, sidebar)
  for _, map in ipairs(mapped[buf] or {}) do
    pcall(vim.keymap.del, map[1], map[2], { buffer = buf })
  end
  for other in pairs(mapped) do
    if not vim.api.nvim_buf_is_valid(other) then
      mapped[other] = nil
    end
  end
  mapped[buf] = {}

  local taken = { n = taken_keys(buf, 'n'), x = taken_keys(buf, 'x') }
  for _, action in ipairs(registry.resolved(config.actions or {})) do
    for _, mode in ipairs(action.modes) do
      for _, key in ipairs(action.keys) do
        local id = normalize(key)
        if taken[mode][id] then
          warn_once(action, mode, key)
        else
          taken[mode][id] = true
          vim.keymap.set(mode, key, callback(sidebar, action, mode), {
            buffer = buf,
            silent = true,
            desc = "Pile: " .. (action.desc or action.name),
          })
          table.insert(mapped[buf], { mode, key })
        end
      end
    end
  end
end

--- Map the actions again in the open sidebar, after they or the `actions` option changed
function M.reapply()
  local buf = require('pile.globals').sidebar_buf
  if buf and vim.api.nvim_buf_is_valid(buf) then
    M.apply(buf, require('pile.windows.sidebar'))
  end
end

return M
