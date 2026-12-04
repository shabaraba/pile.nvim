# Lua API and troubleshooting

## Lua API

`require("pile")` is the stable API, for keymaps and for other plugins. Modules under `pile.*`
other than `pile` itself are internal and may change without notice.

```lua
local pile = require("pile")

pile.setup(opts)               -- optional, see configuration.md
pile.toggle_sidebar()          -- :PileToggle
pile.switch_to_next_buffer()   -- :PileGoToNextBuffer
pile.switch_to_prev_buffer()   -- :PileGoToPrevBuffer
pile.move_buffer_up()          -- :PileMoveBufferUp; returns whether the buffer moved
pile.move_buffer_down()        -- :PileMoveBufferDown; returns whether the buffer moved
pile.tab_label(tabnr)          -- name of tab `tabnr` (nil or 0: current), see below
```

```lua
vim.keymap.set("n", "<leader>pp", require("pile").toggle_sidebar, { desc = "Pile: toggle sidebar" })
```

Rules that every function follows:

- They initialize pile on first use if it has not initialized yet, except `tab_label`, which only
  reads the name, and the mark provider, action and selection functions (see below).
- They never print or notify. Functions that can fail return `ok, err`: `true` on success, or
  `false` and a message. The `:Pile*` commands call them and print the outcome.
- Tables they return are new copies; changing them does not change the sidebar or what sessions
  save.

### Reading the groups

`get_groups()` returns what the sidebar shows, in the same order: one group per tab, then the
unassigned group when it has buffers.

```lua
for _, group in ipairs(require("pile").get_groups()) do
  print(group.label, #group.buffers)
end
```

| Group field | Value |
|---|---|
| `tab` | Tabpage handle; `nil` for the unassigned group |
| `tabnr` | Tab number; `nil` for the unassigned group |
| `label` | Header text: the name, `Tab N`, or `Unassigned` |
| `name` | The tab's name (`vim.t.pile_name`); `nil` when it has none |
| `buffers` | The group's buffers, in sidebar order |

| Buffer field | Value |
|---|---|
| `buf` | Buffer number |
| `path` | Full buffer name |
| `display_name` | Text of the line: the display name, else the file name (with a directory prefix when names clash) |
| `alias` | Display name; `nil` when it has none |
| `modified` | Whether the buffer has unsaved changes |
| `git_status` | Git status letter (`M`, `A`, `D`, `R`, `?` ...), or `nil` |
| `window_ids` | Windows of the group's tab that show the buffer |

`get_window_color(winid)` returns the color of a window's indicator, from
`window_indicator.colors` (such as `"#E06C75"`), or `nil`.

Git status and window colors are kept up to date only while the sidebar is open: `git_status` may
be out of date and `get_window_color()` may return `nil` while it is closed.

### Creating and updating groups

A group is a tab, so creating a group opens a tab. To show a changing list (such as the files
changed in the last step of a task) under one header, find the group by name and update it instead
of creating a new one each time.

```lua
local pile = require("pile")

--- Show `paths` (full paths), in this order, in the group named `name`
local function show(name, paths)
  local tab = pile.find_group(name)
  if not tab then
    return pile.create_group({ name = name, paths = paths, focus = false })
  end
  -- Add first, so that the group never runs empty while its windows switch buffers
  pile.add_to_group(tab, paths)
  local bufs = vim.tbl_map(vim.fn.bufnr, paths)
  for _, group in ipairs(pile.get_groups()) do
    if group.tab == tab then
      local stale = vim.tbl_filter(function(b) return not vim.tbl_contains(bufs, b.buf) end, group.buffers)
      pile.remove_from_group(tab, vim.tbl_map(function(b) return b.buf end, stale))
    end
  end
  pile.set_group_order(tab, bufs)
  return tab
end
```

The three calls run in one turn of the event loop, so `PileGroupsChanged` fires once.

| Function | Does |
|---|---|
| `create_group(opts)` | Opens a last tab named `opts.name` whose group holds `opts.paths` (file paths) or `opts.bufs` (buffer numbers), in this order. Returns the tabpage, or `nil, err` |
| `find_group(name)` | Returns the first tab with this name, or `nil`. `Tab N` labels of unnamed tabs never match |
| `add_to_group(tab, items)` | Adds file paths and buffer numbers to the end of the group; buffers it already has stay where they are |
| `remove_from_group(tab, bufs)` | Takes buffers out of the group. Its windows showing them switch to another of its buffers, or to a new empty buffer when it has no other; the buffers stay open |
| `set_group_order(tab, bufs)` | Puts the group's buffers in this order; buffers left out follow in their current order |
| `set_group_name(tab, name)` | Names the tab; `nil` or `""` removes the name |

`create_group()` options:

| Option | Default | |
|---|---|---|
| `name` | required | Tab name |
| `paths` / `bufs` | `{}` | Give one of them. A path without a buffer gets a listed buffer; the file is read when shown |
| `focus` | `true` | `false` stays on the current tab |
| `persist` | `true` | `false` leaves the tab out of sessions. Its buffers are still saved and come back unassigned |

All but `create_group` and `find_group` return `ok, err`. `tab` may be `0` for the current tab.
Each call redraws the sidebar, and `PileGroupsChanged` fires once for it (or once for several
calls made together). Groups are saved in
sessions like tabs you create yourself.

Only listed buffers appear in the sidebar (see
[configuration.md](configuration.md#exclude--include)); a buffer number of an unlisted buffer joins
the group but is not shown.

### Marks on buffer lines

A mark provider adds a mark to the right end of buffer lines, next to the git status and `●`:

```lua
local pile = require("pile")

pile.register_mark_provider("my-plugin", function(buffer)
  if is_busy(buffer.buf) then
    return { text = "●", hl = "DiagnosticWarn" }
  end
end, { priority = 50 })

-- When is_busy() may have changed:
pile.refresh()
```

| Function | Does |
|---|---|
| `register_mark_provider(name, fn, opts)` | Calls `fn(buffer)` for each buffer line when the sidebar draws. `buffer` has the fields of a `get_groups()` buffer. `fn` returns `{ text, hl }` (`hl` optional) or `nil` for no mark. Registering a name again replaces the provider |
| `unregister_mark_provider(name)` | Removes the provider |
| `refresh()` | Redraws the sidebar soon, asking every provider again; calls in quick succession redraw once |

`opts.priority` (default `50`) orders the marks from left to right, lower first. The built-in
providers are `git` (`100`) and `modified` (`200`); they cannot be removed or replaced (turn them
off with `marks.git` / `marks.modified`). The marks of all providers are joined with spaces into
the right-aligned part of the line.

Providers run while the sidebar draws, so keep them fast: compute the state elsewhere and call
`refresh()` when it changes. When a provider throws or returns something other than `nil` or a
`{ text, hl }` table, its mark is left out, the error is logged, and a notification is shown once
(again after the provider is registered anew); the rest of the sidebar draws as usual.

These functions and `refresh()` do not initialize pile, so a plugin may register its provider while
it loads, before your `setup()`. All but `refresh()` return `ok, err`.

### Sidebar selection and actions

`get_selection()` returns what the sidebar's cursor line, or its visual selection, points at:

```lua
{
  buffers = { ... },   -- buffers with the fields of get_groups() buffers, each once
  group = { ... },     -- the group (fields of get_groups()) when exactly one header line is selected
}
```

A header line stands for all buffers of its group. `get_selection()` returns `nil` when the current
window is not the sidebar, and while the sidebar shows its path editor (`e`).

`register_action(name, def)` maps keys in the sidebar that call `def.fn(selection)`:

```lua
require("pile").register_action("my-plugin.add", {
  keys = "ga",               -- a key or a list of keys
  modes = { "n", "x" },      -- normal and/or visual mode; default { "n" }
  desc = "Add to my plugin", -- shown as "Pile: Add to my plugin" in :map
  fn = function(selection)
    for _, buffer in ipairs(selection.buffers) do
      -- ...
    end
  end,
})
```

| Function | Does |
|---|---|
| `register_action(name, def)` | Maps the action in the sidebar. Registering a name again replaces the action |
| `unregister_action(name)` | Removes the action's keys |
| `get_selection()` | See above |

The keys work only in the sidebar buffer. In visual mode, the action gets the selected lines and the
selection ends. Actions do not run while the sidebar's path editor (`e`) is open. If `fn` throws,
the error is logged and shown.

Users choose the keys with the [`actions` option](configuration.md#actions): it can replace an
action's keys or turn it off, by the name you registered. A key the sidebar already uses (`dd`,
`p`, `<CR>` ...) keeps its built-in meaning: the action is not mapped to it and a warning is shown.
Prefix names with your plugin's name to keep them apart.

These functions do not initialize pile, so a plugin may register its actions while it loads.
`register_action` and `unregister_action` return `ok, err`.

### Sessions

```lua
pile.get_current_session()      -- name of the current session
pile.list_sessions()            -- { { name, buffer_count, last_updated }, ... }, by name
pile.save_session(name)         -- name optional: the current session
pile.restore_session(name)      -- name optional: the current session
pile.switch_session(name)       -- save the current session, then restore `name` and make it current
pile.create_session(name)       -- save the buffers as a new session; the current one stays current
pile.delete_session(name)       -- neither the current session nor `default`
```

All but the first two return `ok, err`. `last_updated` is a Unix time (`os.time()`). See
[sessions.md](sessions.md) for what a session holds.

```lua
local ok, err = require("pile").switch_session("review")
if not ok then
  vim.notify(err, vim.log.levels.WARN)
end
```

### Events

pile fires `User` autocmds. `ev.data` holds the details:

| Pattern | When | `ev.data` |
|---|---|---|
| `PileGroupsChanged` | A tab's buffers, their order or the tab's name changed, or a tab was opened, closed or moved | `{ tabs = { tabpage, ... } }` |
| `PileSessionChanged` | After a session is saved, restored (also on startup) or switched to | `{ name, action = "save" \| "restore" \| "switch" }` |
| `PileSidebarOpened` | After the sidebar opens | `{ buf, win, tab }` |
| `PileSidebarClosed` | After the sidebar closes | `{ buf, win, tab }` (no longer valid; `win` is nil when the current tab had no sidebar window) |

`PileGroupsChanged` is fired once for all changes made in one turn of the event loop, on the next
turn. `tabs` lists the tabs whose group changed; it may hold tabs that have closed since, and lists
every tab when the shared buffer order changed. Read the new state with `get_groups()`:

```lua
vim.api.nvim_create_autocmd("User", {
  pattern = "PileGroupsChanged",
  callback = function()
    local groups = require("pile").get_groups()
    -- ...
  end,
})
```

`PileSessionChanged` is fired right away. After a restore or switch, `PileGroupsChanged` follows
on the next turn. Creating or deleting a session does not change the current session and fires
nothing, and neither does the automatic save on exit (`session.auto_save`).

The sidebar is open or closed in every tab at once. `PileSidebarOpened` and `PileSidebarClosed`
are fired when it is toggled, with the window of the current tab; the sidebar windows that appear
when you enter another tab fire nothing.

### Showing tab names in the tabline

Neovim's tabs have no names, and the default tabline shows the buffer of each tab. To show the
names given in the sidebar (see [edit-mode.md](edit-mode.md)):

- Without a tabline plugin, set `tabline.enabled = true` (see
  [configuration.md](configuration.md#tabline)); pile then sets `'tabline'` itself.
- With a tabline plugin or your own `'tabline'`, keep the option off and call `tab_label()`. It
  returns the same text as the sidebar header: the name, or `Tab N` when the tab has none.

With [lualine](https://github.com/nvim-lualine/lualine.nvim):

```lua
tabline = {
  lualine_a = {
    { "tabs", mode = 1, fmt = function(_, context) return require("pile").tab_label(context.tabnr) end },
  },
},
```

In your own `'tabline'`, escape `%` in the label: `require("pile").tab_label(i):gsub("%%", "%%%%")`.

To fall back to your tabline's own label for unnamed tabs, read the tab-local variable instead:
`vim.t[tabpage].pile_name` (or `gettabvar(tabnr, 'pile_name')`) is `nil` / empty when the tab has
no name.

## Health check

`:checkhealth pile` checks:

- the Neovim version (0.10+)
- nvim-window-picker, the icon provider and the `git` executable
- option types and `exclude` / `include` filename patterns
- whether the session directory is writable

## Troubleshooting

Start with `:checkhealth pile`.

### `pile.nvim: s1n7ax/nvim-window-picker is not installed`

The dependency is missing or loads after pile. Add it to `dependencies` (lazy.nvim) / `requires`
(packer). Until then, `<CR>` in the sidebar fails when there are several windows to choose from.

### `E492: Not an editor command: PileToggle`

`plugin/pile.lua` was not sourced: the plugin is not on `'runtimepath'`, or your plugin manager has
not loaded it yet (lazy-loading). Commands exist as soon as the plugin is loaded.

### A buffer is missing from the sidebar

The sidebar shows listed buffers only. Check `:ls!` — if the buffer is marked `u` (unlisted), add it
with `include`. Also check your `exclude` patterns. See
[configuration.md](configuration.md#exclude--include).

### Reordering or `:PileSort` does nothing

`session.preserve_order` must be `true`.

### The sidebar shows buffers from another project

Sessions are keyed by the git root of the **current directory** at the time of the call. After
`:cd` into another repository, the other project's session and order apply.

### Git marks do not appear

`git` must be on `$PATH` and the file must be inside a repository. Marks refresh only while the
sidebar is open; focus Neovim again or write the file to trigger a refresh.

### Collecting a log

```lua
require("pile").setup({ debug = { enabled = true, level = "debug" } })
```

Reproduce the problem and include the `[pile.nvim]` messages (`:messages`) in the issue.
