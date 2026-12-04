--- require("pile"): setup() and the public API (see handbook/api.md)
local config = require("pile.config")
local log = require("pile.log")
local session = require("pile.features.session")

local M = {}

local initialized = false
local restore_scheduled = false

local function check_dependencies()
  log.trace("Checking dependencies...")
  if not pcall(require, "window-picker") then
    vim.notify(
      "pile.nvim: s1n7ax/nvim-window-picker is not installed; opening a buffer with several windows will fail. Run :checkhealth pile",
      vim.log.levels.WARN
    )
    return false
  end
  log.trace("All dependencies found")
  return true
end

--- Restore the session once per Neovim instance
--- The option is read when the timer fires, so a setup() call that follows the
--- automatic initialization (plugin/pile.lua) can still turn it off.
local function schedule_auto_restore()
  if restore_scheduled then
    return
  end
  restore_scheduled = true

  vim.defer_fn(function()
    if config.session and config.session.auto_restore then
      require("pile.features.session.announce")("restore", nil, session.auto_restore())
    end
  end, 100)
end

--- Configure pile.nvim
--- Optional: plugin/pile.lua initializes pile with `vim.g.pile` (or the defaults)
--- when setup() has not been called. Calling it again replaces the configuration.
--- @param opts table|nil Options, merged over `vim.g.pile`
function M.setup(opts)
  opts = vim.tbl_deep_extend("force", vim.g.pile or {}, opts or {})

  if not initialized then
    check_dependencies()
  end
  initialized = true

  config.setup(opts)
  require("pile.tabline").apply(config.tabline.enabled)
  require("pile.highlights").setup()
  require("pile.autocmds").setup()
  require("pile.windows.sidebar.action_keymaps").reapply()
  schedule_auto_restore()
end

--- Initialize with `vim.g.pile` unless setup() already ran
function M.ensure_initialized()
  if not initialized then
    M.setup()
  end
end

function M.is_initialized()
  return initialized
end

-- Public functions work without an explicit setup(): the first call initializes pile
local api = require("pile.api")
for name, fn in pairs(api.functions) do
  M[name] = api.without_setup[name] and fn or function(...)
    M.ensure_initialized()
    return fn(...)
  end
end

return M
