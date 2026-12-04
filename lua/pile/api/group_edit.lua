--- Public API: changing the buffers, order and name of a tab's group
local buffers = require('pile.buffers')
local groups = require('pile.buffers.groups')
local input = require('pile.api.group_input')
local membership = require('pile.buffers.membership')
local sidebar = require('pile.windows.sidebar')
local tab_names = require('pile.tab_names')
local transfer = require('pile.features.transfer')

local M = {}

--- @return number[] The group's buffers in sidebar order
local function group_bufs(tab)
  return vim.tbl_map(function(buffer)
    return buffer.buf
  end, groups.of_tab(buffers.get_list(), tab))
end

--- `first` in their order, then the rest of `all` in theirs
local function put_first(first, all)
  local result, seen = {}, {}
  for _, list in ipairs({ first, all }) do
    for _, buf in ipairs(list) do
      if not seen[buf] then
        seen[buf] = true
        table.insert(result, buf)
      end
    end
  end
  return result
end

--- Wrap `fn(target, value)`: `tab` (0 for the current tab) becomes `target` and `value` is
--- checked with `check` first; the sidebar is redrawn after a change
--- @return fun(tab: number, value: any): boolean, string|nil
local function on_tab(check, fn)
  return function(tab, value)
    local target, err = input.tab(tab)
    if not target then
      return false, err
    end
    local checked
    checked, err = check(value)
    if checked == nil then
      return false, err
    end
    fn(target, checked)
    sidebar.update()
    return true
  end
end

local function optional_name(name)
  if name ~= nil and type(name) ~= 'string' then
    return nil, "a name must be a string"
  end
  return name or false
end

--- Add file paths and buffer numbers to the end of a tab's group; buffers it already has stay
--- where they are
M.add_to_group = on_tab(input.buffers, function(target, bufs)
  local order = put_first(group_bufs(target), bufs)
  for _, buf in ipairs(bufs) do
    membership.add(target, buf)
  end
  membership.set_order(target, order)
end)

--- Take buffers out of a tab's group; its windows showing them switch to another of its buffers
M.remove_from_group = on_tab(input.buffer_numbers, function(target, bufs)
  for _, buf in ipairs(bufs) do
    if membership.has(target, buf) then
      transfer.detach(target, buf)
    end
  end
end)

--- Put the group's buffers in this order; buffers left out follow in their current order
M.set_group_order = on_tab(input.buffer_numbers, function(target, bufs)
  membership.set_order(target, put_first(bufs, group_bufs(target)))
end)

--- Name a tab's group; nil or "" removes the name
M.set_group_name = on_tab(optional_name, function(target, name)
  tab_names.set(target, name or nil)
end)

return M
