# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project Overview

pile.nvim is a Neovim plugin (Neovim 0.10+) that provides a vertical buffer sidebar, displaying open buffers like stacked books. Buffers can be reordered, aliased and renamed by editing the sidebar, and the order is persisted per project as sessions.

## Development Commands

Since this is a Lua-based Neovim plugin, there is no build process. Testing is done by loading the plugin in Neovim (nvim-window-picker must be on the runtimepath):

```bash
# Test in Neovim (from plugin directory); setup() is optional
nvim --cmd "set rtp+=." --cmd "set rtp+=/path/to/nvim-window-picker"

# Check the environment and options
nvim --cmd "set rtp+=." +"checkhealth pile"
```

## Architecture

```
plugin/
└── pile.lua           # Defines user commands; auto-initializes on VimEnter (setup() optional)
doc/
└── pile.txt           # Vimdoc (:help pile)
handbook/              # Detailed user documentation (Markdown)
lua/pile/
├── init.lua           # setup()/ensure_initialized(); re-exports pile.api with auto-initialization
├── highlights.lua     # Highlight groups
├── autocmds.lua       # Augroup `Pile`
├── events.lua         # User autocmds; coalesces PileGroupsChanged
├── groups_watch.lua   # Marks groups changed when tabs open, close or move
├── health.lua         # :checkhealth pile
├── config.lua         # Configuration management with defaults
├── api/               # Public API parts merged by api/init.lua (sidebar, buffers, tabs, groups, group_create, group_edit, marks, actions, sessions); group_input.lua is a shared helper
├── commands/          # :Pile* command handlers; call the API and print the outcome
├── globals.lua        # Shared state (sidebar_buf, sidebar_win)
├── log.lua            # Leveled logging (error/warn/info/debug/trace)
├── icons.lua          # File icon lookup (mini.icons / nvim-web-devicons)
├── git_status.lua     # Async `git status --porcelain` cache per repository
├── window_colors.lua  # Color assignment for window indicators
├── tab_names.lua      # Tab names in the tab-local variable `pile_name`
├── tab_flags.lua      # Transient tabs (`pile_transient`) that sessions leave out
├── tabline.lua        # Optional 'tabline' showing tab names (tabline.enabled)
├── buffers/
│   ├── init.lua       # Buffer list, aliases, open in window, next/prev navigation
│   ├── filter.lua     # Listed/unlisted filtering, exclude/include rules
│   ├── membership.lua # Which tabs each buffer belongs to, and each tab's own order
│   ├── groups.lua     # One group per tab plus the unassigned group; sidebar rows
│   ├── snapshot.lua   # Groups and buffers in the public API's shape (fresh copies)
│   └── disambiguate.lua # Path prefixes for buffers sharing a file name
├── features/
│   ├── aliases.lua    # Aliases follow buffer renames; :PilePruneAliases
│   ├── session/       # Save/restore buffers, window layout and tab groups (names, members, order)
│   ├── reorder.lua    # Persisted custom buffer order
│   ├── list_moves.lua # Pure moves within a list
│   ├── transfer.lua   # Move and share buffers between tab groups
│   ├── register.lua   # Sidebar cut/yank/paste register
│   ├── sort.lua       # :PileSort keys
│   └── file_rename.lua # Rename files on disk + LSP willRenameFiles/didRenameFiles
├── registry/
│   ├── mark_providers.lua # Registered mark providers, ordered by priority (no pile.* dependencies)
│   └── actions.lua    # Registered sidebar actions; applies the `actions` option
├── storage/
│   ├── json_store.lua   # Cached, atomically written JSON file
│   └── session_store.lua # Per-project sessions and aliases (stdpath('data')/pile)
├── utils/
│   └── git.lua        # git root lookup
└── windows/
    ├── init.lua       # Window utilities (get_available_windows, set_buffer)
    ├── layout.lua     # Split-tree snapshots; re-applies split ratios after toggle/restore
    ├── picker.lua     # nvim-window-picker integration
    ├── preview.lua    # Floating preview that follows the sidebar cursor
    └── sidebar/
        ├── init.lua     # Sidebar lifecycle, autocmds, PileSidebarOpened/Closed
        ├── scheduler.lua # Debounces update requests
        ├── render.lua   # Lines, current-buffer highlight, window indicators
        ├── keymaps.lua  # Sidebar keymaps (open, cut/yank/paste, reorder)
        ├── action_keymaps.lua # Keys of registered actions; built-in keys win
        ├── selection.lua # Buffers/group under the cursor or visual selection
        ├── marks.lua    # Right-aligned marks from the mark providers; isolates provider errors
        ├── builtin_marks.lua # git (priority 100) and modified (200) providers
        ├── separators.lua # Virtual lines above tab headers (tab_separator)
        ├── truncate.lua # Conceals the tail of a name (shown as …) so marks, icon and indicator fit the width
        ├── status_watch.lua # Autocmds that refresh modified/git state
        ├── inline_edit.lua # Aliases/tab names edited directly in the sidebar buffer
        ├── edit_mode.lua  # Editable path buffer for file renames (e)
        └── edit_apply.lua # Collects edited lines; applies aliases, paths and tab names
```

### Key Design Patterns

- **Optional setup**: `plugin/pile.lua` defines commands and calls `require('pile').ensure_initialized()` on VimEnter. `setup(opts)` merges `opts` over `vim.g.pile` and is idempotent (augroup `Pile` is cleared); public functions in `init.lua` auto-initialize, except those an API part lists in its `without_setup` set
- **Public API**: `require('pile')` re-exports `lua/pile/api/*`. API functions never print; they return `ok, err`, and return copies built by `buffers/snapshot.lua`. Commands (`lua/pile/commands/`) print. Dependencies point one way: events → tab_names/membership/snapshot → features → windows/sidebar → api → init/commands
- **Events**: code that changes membership, order or tab names calls `events.mark_groups_dirty()`; `events.lua` fires `PileGroupsChanged` once on the next tick
- **Shared State**: `globals.lua` holds sidebar window/buffer references used across modules
- **Duplicate File Handling**: `buffers/disambiguate.lua` prefixes the shortest distinguishing directory
- **Auto-updates**: `sidebar/init.lua` registers autocmds (BufAdd, BufEnter, BufLeave, FileType) and debounces redraws
- **oil.nvim Integration**: Buffer filtering excludes oil.nvim buffers

### User Commands

- `:PileToggle`, `:PileGoToNextBuffer`, `:PileGoToPrevBuffer`
- `:PileMoveBufferUp`, `:PileMoveBufferDown`, `:PileSort[!] {key}`
- `:PileSaveSession`, `:PileRestoreSession`, `:PileCreateSession`, `:PileSwitchSession`, `:PileDeleteSession`, `:PileListSessions`
- `:PilePruneAliases`

### Sidebar Keymaps

- `<CR>` open, `K` preview, `dd`/`yy`/`p`/`P` register (visual `d`/`y`), `D` wipe buffer
- `<C-j>`/`<C-k>` reorder (normal and visual)
- Editing a line in place (`ciw`, `cc` ...) sets an alias, or a tab name on a header
- `e` edit file paths (`:w` applies, `q` cancels)
- Keys of actions other plugins register (`register_action`); the `actions` option remaps or disables them

## Configuration

Debug logging can be enabled via setup (or `vim.g.pile`):

```lua
require('pile').setup({
  debug = {
    enabled = true,
    level = "debug"  -- "error", "warn", "info", "debug", "trace"
  }
})
```

## Dependencies

- **Required**: s1n7ax/nvim-window-picker (choosing the target window)
- **Optional**: mini.icons or nvim-web-devicons (icons), git (status marks, per-project sessions)

## Documentation

User-facing behavior is documented in three places; update all that apply when behavior changes:

- `README.md` — overview, install, defaults, command/keymap tables
- `handbook/*.md` — detailed behavior
- `doc/pile.txt` — vimdoc (`:helptags doc` must succeed; keep lines ≤ 78 chars)

## Development Workflow

Per `.github/copilot-instructions.md`:

- GitHub owner: `shabaraba`
- Tasks managed via GitHub Issues
- Debug output: pipe to `.github/working/output.log`, then delete after inspection
- Commit messages: Semantic Commit Messages in English (feat/fix/chore/test/refactor)
- PR titles: Semantic Commit Messages style
- PR body: Japanese

### Custom Command Prefixes

- `:input` - Read and understand content, do not implement
- `:research` - Research task using web/sources, no implementation
- `:invest` - Investigate existing code, plan, test code only
- `:impl` - Implement with branch, tests, build verification
- `:refactor` - Redesign without breaking existing functionality
