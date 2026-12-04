--- User autocmds that other plugins listen to
--- PileGroupsChanged is coalesced: every change to tab membership, order, names
--- or the tab list made in one turn of the event loop fires it once, on the next.
local M = {}

local dirty = {}
local all_dirty = false
local scheduled = false
local silent = false
local detectors = {}

--- @param pattern string User autocmd pattern, such as "PileSessionChanged"
--- @param data table|nil Passed to the autocmd callback as `ev.data`
function M.emit(pattern, data)
  vim.api.nvim_exec_autocmds("User", { pattern = pattern, modeline = false, data = data })
end

local function flush()
  for _, detect in ipairs(detectors) do
    detect()
  end
  if all_dirty then
    for _, tab in ipairs(vim.api.nvim_list_tabpages()) do
      dirty[tab] = true
    end
  end
  local tabs = vim.tbl_keys(dirty)
  dirty, all_dirty = {}, false
  -- Cleared before emitting so that changes made by listeners fire again
  scheduled = false
  if #tabs > 0 then
    table.sort(tabs)
    M.emit("PileGroupsChanged", { tabs = tabs })
  end
end

--- Check for changes on the next turn of the event loop, even if none was marked
function M.request_check()
  if not scheduled then
    scheduled = true
    vim.schedule(flush)
  end
end

--- Record that the group of `tab` changed
--- @param tab number|nil Tabpage; nil means every tab
function M.mark_groups_dirty(tab)
  if silent then
    return
  end
  if tab then
    dirty[tab] = true
  else
    all_dirty = true
  end
  M.request_check()
end

--- Run `detect` at the start of every flush; it may mark tabs dirty
function M.on_flush(detect)
  table.insert(detectors, detect)
end

--- Run `fn` without recording changes, for state pile sets up on its own
function M.silently(fn)
  local was_silent = silent
  silent = true
  local ok, err = pcall(fn)
  silent = was_silent
  if not ok then
    error(err, 0)
  end
end

return M
