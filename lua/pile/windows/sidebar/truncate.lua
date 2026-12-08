--- Shortens a name on screen (by concealing its tail) so the decorations around it fit the sidebar
local M = {}

M.ELLIPSIS = "\226\128\166"

--- @param virt_text table[] virt_text chunks
--- @return number display width of the chunks
function M.chunks_width(virt_text)
  local width = 0
  for _, chunk in ipairs(virt_text) do
    width = width + vim.fn.strdisplaywidth(chunk[1])
  end
  return width
end

--- @param win number Sidebar window
--- @return number|nil columns available for text, or nil when the window is unknown
function M.text_width(win)
  if not (win and vim.api.nvim_win_is_valid(win)) then
    return nil
  end
  local info = vim.fn.getwininfo(win)[1]
  return info.width - info.textoff
end

--- @param text string
--- @param max_width number Display width the name and its ellipsis may take
--- @return number|nil byte offset where the hidden tail starts, nil when the text fits
function M.cut_offset(text, max_width)
  if max_width < 1 or vim.fn.strdisplaywidth(text) <= max_width then
    return nil
  end
  local keep = math.max(max_width - 1, 0)
  local offset, width = 0, 0
  for _, char in ipairs(vim.fn.split(text, "\\zs")) do
    local char_width = vim.fn.strdisplaywidth(char)
    if width + char_width > keep then
      break
    end
    width = width + char_width
    offset = offset + #char
  end
  return offset
end

return M
