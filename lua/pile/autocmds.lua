--- Autocmds of the augroup "Pile", recreated on every setup()
local config = require("pile.config")
local sidebar = require("pile.windows.sidebar")

local M = {}

function M.setup()
  -- Cleared on every call so that calling setup() again does not stack autocmds
  local group = vim.api.nvim_create_augroup("Pile", { clear = true })

  vim.api.nvim_create_autocmd({"WinNew", "WinEnter", "BufEnter", "BufWinEnter"}, {
    group = group,
    pattern = "*",
    callback = function()
      sidebar.schedule_update()
    end
  })

  require("pile.features.aliases").follow_buffer_renames(group, sidebar.schedule_update)
  require("pile.buffers.membership").setup(group)
  require("pile.groups_watch").setup(group)

  vim.api.nvim_create_autocmd("VimLeavePre", {
    group = group,
    pattern = "*",
    callback = function()
      if config.session and config.session.auto_save then
        require("pile.features.session").auto_save()
      end
    end
  })
end

return M
