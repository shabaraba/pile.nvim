--- The git status and unsaved-changes marks, as mark providers
local config = require 'pile.config'
local registry = require 'pile.registry.mark_providers'

local GIT_HIGHLIGHTS = {
  ['?'] = "PileGitUntracked",
  A = "PileGitAdded",
  D = "PileGitDeleted",
}

registry.register("git", function(buffer)
  if config.marks.git and buffer.git_status then
    return { text = buffer.git_status, hl = GIT_HIGHLIGHTS[buffer.git_status] or "PileGitModified" }
  end
end, { priority = 100, builtin = true })

registry.register("modified", function(buffer)
  if config.marks.modified and buffer.modified then
    return { text = "\226\151\143", hl = "PileModified" }
  end
end, { priority = 200, builtin = true })
