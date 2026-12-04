--- Checks and conversions shared by the group-writing API
local membership = require('pile.buffers.membership')

local M = {}

--- @param tab number|nil Tabpage; 0 means the current tab
--- @return number|nil tab
--- @return string|nil err
function M.tab(tab)
  if tab == 0 then
    return vim.api.nvim_get_current_tabpage()
  end
  if type(tab) ~= 'number' or not vim.api.nvim_tabpage_is_valid(tab) then
    return nil, "invalid tab: " .. tostring(tab)
  end
  return tab
end

--- Buffers for a list of file paths and buffer numbers, in the same order
--- A path that has no buffer gets a listed one; the file is read when it is shown.
--- @param items (string|number)[]
--- @return number[]|nil bufs
--- @return string|nil err
function M.buffers(items)
  if type(items) ~= 'table' then
    return nil, "expected a list of paths or buffer numbers"
  end
  local bufs, err = {}, nil
  membership.quietly(function()
    for _, item in ipairs(items) do
      if type(item) == 'string' and item ~= '' then
        local buf = vim.fn.bufadd(vim.fn.fnamemodify(item, ':p'))
        vim.bo[buf].buflisted = true
        table.insert(bufs, buf)
      elseif type(item) == 'number' and vim.api.nvim_buf_is_valid(item) then
        table.insert(bufs, item)
      else
        err = "invalid path or buffer: " .. tostring(item)
        return
      end
    end
  end)
  if err then
    return nil, err
  end
  return bufs
end

--- @param bufs number[]
--- @return number[]|nil bufs
--- @return string|nil err
function M.buffer_numbers(bufs)
  if type(bufs) ~= 'table' then
    return nil, "expected a list of buffer numbers"
  end
  return bufs
end

--- @param opts table Options of create_group(); `paths` and `bufs` exclude each other
--- @return number[]|nil bufs
--- @return string|nil err
function M.group_buffers(opts)
  if opts.paths and opts.bufs then
    return nil, "give either paths or bufs, not both"
  end
  return M.buffers(opts.paths or opts.bufs or {})
end

return M
