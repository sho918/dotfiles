-- dffy's actions in Rex's command palette, each on the repository of the
-- focused pane. `dffy rex install` writes this file and loads it from
-- init.lua with setup{ bin = <the dffy that wrote it> }, as Rex runs
-- commands with its server's PATH, which may not have dffy. With a review
-- plugin, setup also gets review = { command = <its command>, title = <its
-- nouns> }. The Review block, block.lua beside it, runs in a process of its
-- own and loads it too, for what both do.

local M = {}

local TERMINAL = "com.superlogical.terminal"

-- The Review block's creator, which is all of its type's name but the last
-- part.
local BLOCK = "dev.dffy.review"

-- What dffy --name-status prints for each of the JSON form's statuses.
local LETTERS = {
  added = "A", deleted = "D", modified = "M", renamed = "R",
  type_changed = "T", unmerged = "U", untracked = "?",
}

-- rex.ui.pick takes at most this many items.
local MAX_ITEMS = 2000

-- The label of the pane Toggle floats, which it finds it by.
local LABEL = "dffy"

-- What the label of a reviewer's pane starts with, before its name. It tells
-- a reviewer from the agent whose change it reads.
local REVIEW_BY = "Review by "

local function trim(s)
  return s:match("^%s*(.-)%s*$")
end

local function first_line(s)
  return trim(s:match("[^\n]*"))
end

-- The directory of a pane: its foreground program's, else the one its
-- shell last reported, a file:// URL when it came through OSC 7.
local function pane_directory(block_id)
  local process = rex.block.call(TERMINAL, "process", { block_id = block_id })
  if process and process.foreground and process.foreground.cwd then
    return process.foreground.cwd
  end
  local reported = rex.block.call(TERMINAL, "pwd", { block_id = block_id })
  if reported and reported.pwd then
    local dir = reported.pwd:gsub("^file://[^/]*", ""):gsub("%%(%x%x)", function(hex)
      return string.char(tonumber(hex, 16))
    end)
    if dir ~= "" then return dir end
  end
end

-- Whether a pane is too narrow for two of them side by side, by the columns
-- the viewer goes by when it starts an agent.
local function narrow(block_id)
  local size = rex.block.call(TERMINAL, "size", { block_id = block_id })
  return size ~= nil and size.columns < 160
end

-- git's output, trimmed, or nil when it fails.
local function git(dir, args)
  local argv = { "git" }
  for _, arg in ipairs(args) do argv[#argv + 1] = arg end
  local r, err = rex.exec(argv, { cwd = dir, timeout = 10 })
  if r == nil then error("dffy: can't run git: " .. err, 0) end
  if r.ok then return trim(r.stdout) end
end

-- The root of the focused pane's repository, where dffy runs: the paths it
-- prints are from there. Checked first, as a dffy that fails in a new split
-- closes it before its error can be read. After it, the context to open panes
-- from: for the Review block, whose repository is the selected row's, that's
-- a terminal beside it.
local function repository(ctx)
  local place = rex.block.call(BLOCK, "place", { block_id = ctx.block_id })
  if place then return place.root, { block_id = place.block_id } end
  local dir = pane_directory(ctx.block_id)
  if not dir then error("dffy: the focused pane has no working directory", 0) end
  local root = git(dir, { "rev-parse", "--show-toplevel" })
  if not root then error("dffy: " .. dir .. " isn't in a git repository", 0) end
  return root, ctx
end

local function command(args)
  local argv = { M.bin }
  for _, arg in ipairs(args) do argv[#argv + 1] = arg end
  return argv
end

-- What dffy, run as `argv` with `args`, printed; when it fails, the action
-- fails with dffy's words.
local function printed(argv, dir, args, stdin)
  local r, err = rex.exec(argv, { cwd = dir, timeout = 20, stdin = stdin })
  if r == nil then error("dffy: " .. err, 0) end
  if not r.ok then
    local said = trim(r.stderr)
    error(said ~= "" and said or ("dffy " .. table.concat(args, " ") .. " failed"), 0)
  end
  return r.stdout
end

-- dffy's output, given `stdin`.
local function dffy(dir, args, stdin)
  return printed(command(args), dir, args, stdin)
end

-- dffy's output, run through the user's login shell as Rex runs a pane's
-- command: the server's own PATH may have none of their agents.
local function dffy_in_shell(dir, args)
  local words = {}
  for _, word in ipairs(command(args)) do
    -- Read the same by sh, bash, zsh and fish.
    words[#words + 1] = "'" .. word:gsub("[\\']", "'\\%0'") .. "'"
  end
  local shell = os.getenv("SHELL") or "/bin/sh"
  -- What the shell's own files print comes before this.
  local script = "echo dffy-begins; " .. table.concat(words, " ")
  return printed({ shell, "-l", "-c", script }, dir, args):match(".*dffy%-begins\r?\n(.*)$") or ""
end

-- dffy ctl's output, or nil when it fails.
local function ctl(dir, args)
  local r, err = rex.exec(command({ "ctl", unpack(args) }), { cwd = dir, timeout = 10 })
  if r == nil then error("dffy: " .. err, 0) end
  if r.ok then return r.stdout end
end

-- Opens dffy in a split beside the focused pane. What's in `how` changes
-- that: `below` it, without taking the focus with `behind`, and with the pane
-- called `label` rather than by what runs in it. With `before`, it's left of
-- or above the pane or split of that id, and takes `ratio` of the space.
-- Returns the new pane.
local function beside(ctx, dir, args, how)
  how = how or {}
  local made, err = rex.session.new_split{
    anchor_id = how.before or ctx.block_id,
    direction = how.below and "vertical" or "horizontal",
    side = how.before and "before" or "after",
    ratio = how.ratio,
    focus = not how.behind,
    layout = {
      block = {
        flavor = TERMINAL .. ".shell",
        label = how.label,
        options = { command = command(args), cwd = dir },
      },
    },
  }
  if made == nil then error(err, 0) end
  return made.block_ids[1]
end

-- Opens a floating pane over a window's others. Returns the new layer.
local function float(window, options, label, focus)
  local layer, err = rex.session.new_layer{
    window_id = window.window_id,
    bounds = { 0.02, 0.02, 0.96, 0.96 },
    focus = focus,
    layout = {
      block = { flavor = TERMINAL .. ".shell", label = label, options = options },
    },
  }
  if layer == nil then error(err, 0) end
  return layer
end

-- The session's windows, the focused pane's first, and that pane's layer.
local function windows(ctx)
  local view, err = rex.session.view{}
  if view == nil then error(err, 0) end
  for at, window in ipairs(view.windows or {}) do
    for _, layer in ipairs(window.layers or {}) do
      for _, block in ipairs(layer.blocks or {}) do
        if block.block_id == ctx.block_id then
          table.insert(view.windows, 1, table.remove(view.windows, at))
          return view.windows, layer
        end
      end
    end
  end
  error("dffy: the focused pane isn't in a window", 0)
end

-- The pane Toggle floated in `layer`, if it did.
local function floated(layer)
  if layer.kind ~= "floating" then return end
  for _, block in ipairs(layer.blocks or {}) do
    if block.label == LABEL then return block.block_id end
  end
end

local function set_layer(layer, state)
  local _, err = rex.session.set_layer_state{
    layer_id = layer.layer_id, state = state, focus = state == "normal",
  }
  if err ~= nil then error(err, 0) end
end

-- Shows and focuses the pane Toggle floated in `layer` of `window`, moving
-- it to the focused pane's window, `here`.
local function summon(here, window, layer)
  if window == here then return set_layer(layer, "normal") end
  -- Rex floats a pane that's there only from its own window's layout, and
  -- putting it there resizes the programs in the window's other panes. So
  -- it's put beside a new floating pane, which is then closed.
  local made = float(here, { command = { "sleep", "60" }, shell = "none" }, nil, false)
  local _, err = rex.session.move_block{
    block_id = floated(layer), anchor_block_id = made.block_ids[1],
  }
  rex.block(made.block_ids[1]):close()
  if err ~= nil then error(err, 0) end
  set_layer(made, "normal")
end

-- The ids of the viewers running in the repository at `root`, by process.
local function viewers(root)
  local out = ctl(root, { "views", "--json" })
  local ids = {}
  for _, view in ipairs(out and rex.json.decode(out).views or {}) do
    if view.worktree == root then ids[view.pid] = string.format("%d", view.view) end
  end
  return ids
end

-- Runs a dffy ctl command on a viewer of the repository at `root` and
-- shows its pane: the first in the session that can do it, from the focused
-- pane's window, whose pane it returns after true, else the only one running
-- elsewhere. Returns false when none could.
local function drive(ctx, root, args)
  local ids = viewers(root)
  if next(ids) == nil then return false end
  local all, tried = windows(ctx), false
  for _, window in ipairs(all) do
    for _, layer in ipairs(window.layers) do
      for _, block in ipairs(layer.blocks or {}) do
        local process = block.creator_name == TERMINAL
          and rex.block.call(TERMINAL, "process", { block_id = block.block_id })
        local id = process and process.foreground and ids[process.foreground.pid]
        tried = tried or id ~= nil
        -- Another viewer's diff may have what this one's doesn't.
        if id and pcall(dffy, root, { "ctl", "--view", id, unpack(args) }) then
          if floated(layer) == block.block_id then
            summon(all[1], window, layer)
          else
            local _, err = rex.session.focus_block{ block_id = block.block_id }
            if err ~= nil then error(err, 0) end
          end
          return true, block.block_id
        end
      end
    end
  end
  return not tried and ctl(root, args) ~= nil
end

-- The default branch to compare with: the branch origin/HEAD names, else
-- main; nil when neither is there.
local function default_base(root)
  local base = git(root, { "symbolic-ref", "--short", "refs/remotes/origin/HEAD" })
    or "main"
  if git(root, { "rev-parse", "--verify", "--quiet", base .. "^{commit}" }) then
    return base
  end
end

-- The current branch's review threads, each its first comment, its last
-- and how many replies it has. While a rebase is stopped HEAD is on no
-- branch, and dffy goes by the one that's rebased.
local function threads(root)
  local file = rex.json.decode(dffy(root, { "comments", "--json" }))
  local tree = M.waiting({ root })[1]
  local branch = tree and tree.branch
  local found, by_id = {}, {}
  for _, c in ipairs(file.comments) do
    if c.in_reply_to then
      local thread = by_id[c.in_reply_to]
      if thread then
        thread.last, thread.replies = c, thread.replies + 1
      end
    -- A thread without a branch shows on every branch.
    elseif c.branch == nil or c.branch == branch then
      by_id[c.id] = { first = c, last = c, replies = 0 }
      found[#found + 1] = by_id[c.id]
    end
  end
  return found, by_id
end

-- A thread as an item to pick, with `detail` at its end.
local function thread_item(thread, detail)
  local c = thread.first
  local title = first_line(c.text)
  local line = c.start and c.start[c.start_side or c.side]
  return {
    id = c.id,
    title = title ~= "" and title or nil,
    subtitle = c.path and line and (c.path .. ":" .. line) or c.path,
    icon = "tag",
    detail = detail,
  }
end

-- The changed files that dffy, given `args`, lists.
local function changed(root, args)
  local files = {}
  for line in dffy(root, args):gmatch("[^\n]+") do
    local file = rex.json.decode(line)
    if file and file.type == "file" then files[#files + 1] = file end
  end
  return files
end

-- Shows the thread `id`, on the file `path`, in a viewer running in the
-- repository that can, or in a new one in a split, which goes where `how`
-- says. Gives the viewer's pane, or nil for one that runs outside of the
-- session.
local function show_thread(ctx, root, id, path, how)
  local shown, block_id = drive(ctx, root, { "focus", id })
  if shown then return block_id end
  -- The viewer finds only threads on the diff's files. The branch's diff has
  -- what's committed too, and the uncommitted one the untracked files.
  local base = default_base(root)
  local function has(args)
    for _, of in ipairs(changed(root, args)) do
      if of.path == path or of.old_path == path then return true end
    end
  end
  local args
  if base and has{ "diff", "--json", "--name-status", "--merge-base", base } then
    args = { "diff", "--watch", "--thread", id, "--merge-base", base }
  elseif has{ "--json", "--name-status" } then
    args = { "--watch", "--thread", id }
  else
    error("dffy: " .. path .. " isn't in the change any more, so there are no lines to show", 0)
  end
  return beside(ctx, root, args, how or { below = narrow(ctx.block_id) })
end

-- Goes to the session's viewer in the repository at `root`, or to a new one on
-- its uncommitted changes, which goes where `how` says. Gives its pane.
local function show_changes(ctx, root, how)
  local _, block_id = drive(ctx, root, { "state" })
  return block_id or beside(ctx, root, { "--watch" }, how)
end

-- What the program in a terminal reports of its state, or nil.
local function reported(block_id)
  local status = rex.block.call(TERMINAL, "program_status", { block_id = block_id })
  return status and status.records and status.records[1]
end

-- Whether dffy's viewer runs in a pane.
local function is_viewer(block)
  local record = block.creator_name == TERMINAL and reported(block.block_id)
  return record and record.effective_app == "dffy"
end

-- The session's agents, which are the programs that report their state to
-- Rex, each with its pane, its directory and what it says it does. One dffy
-- started to review is there without a state too, as not every agent reports.
local function agents()
  local all, err = rex.session.list_blocks{}
  if all == nil then error(err, 0) end
  local found = {}
  for _, block in ipairs(all.blocks or {}) do
    if block.creator_name == TERMINAL then
      local record = reported(block.block_id)
      local reviewer = (block.label or ""):match("^" .. REVIEW_BY .. "(.+)$")
      -- The viewer reports its state too.
      if record and record.effective_app == "dffy" then record = nil end
      if record or reviewer then
        record = record or {}
        found[#found + 1] = {
          block_id = block.block_id,
          name = reviewer or record.app or record.effective_app or block.label or "?",
          state = record.state,
          waits_for = record.kind,
          says = record.msg or record.title,
          reviewer = reviewer ~= nil,
          dir = pane_directory(block.block_id),
        }
      end
    end
  end
  return found
end

-- The agent among `all` that's in the middle of changing the working tree of
-- one of `dirs`, by name; nil when none is. One that waits for the user is.
local function writer(all, dirs)
  for _, agent in ipairs(all) do
    local at_work = agent.state == "working" or agent.state == "blocked"
    if at_work and not agent.reviewer and dirs[agent.dir] then return agent.name end
  end
end

-- The agents that can review, each with what's still to know before one is
-- started.
local function reviewers(root)
  local found = {}
  for line in dffy_in_shell(root, { "agents", "review", "--list" }):gmatch("[^\n]+") do
    local name, still = line:match("^(%S+)%s*(.*)$")
    found[#found + 1] = { id = name, title = name, subtitle = still ~= "" and still or nil }
  end
  return found
end

-- Starts an agent on a review in a split of the focused pane, without taking
-- the focus with `behind`.
local function review(ctx, root, name, behind)
  -- Without changes it wouldn't start, and the split would close on that.
  if trim(dffy(root, { "--name-only" })) == "" then
    error("dffy: no changes in " .. root, 0)
  end
  local args = { "agents", "review", "--with", name }
  beside(ctx, root, args, {
    below = narrow(ctx.block_id), behind = behind, label = REVIEW_BY .. name,
  })
end

-- The session's Review block, if it has one.
local function review_block()
  local all = rex.session.list_blocks{}
  for _, block in ipairs(all and all.blocks or {}) do
    if block.creator_name == BLOCK then return block.block_id end
  end
end

-- Opens the Review block on the repository at `root`, down the left of the
-- focused pane's window.
local function open_block(ctx, root)
  local all, layer = windows(ctx)
  local anchor = ctx.block_id
  for _, of in ipairs(all[1].layers) do
    local split = of.kind == "tiled" and of.layout and of.layout.split
    if split and of.layer_id == layer.layer_id then anchor = split.split_id end
  end
  local made, err = rex.session.new_split{
    anchor_id = anchor, direction = "horizontal", side = "before", ratio = 0.28, focus = true,
    layout = rex.layout.block{ flavor = BLOCK .. ".pane", options = { dir = root } },
  }
  if made == nil then error(err, 0) end
  return made.block_ids[1]
end

-- Changes the comments file by one of dffy comments apply's operations.
local function apply(root, operation)
  dffy(root, { "comments", "apply" }, rex.json.encode({ operation }))
end

-- What the Review block does as the actions do.
M.agents, M.writer, M.reviewers, M.review = agents, writer, reviewers, review
M.show_thread, M.show_changes, M.windows = show_thread, show_changes, windows
M.is_viewer, M.narrow = is_viewer, narrow

-- The threads `ids` of the working tree at `root`, as items to pick, and the
-- file each is on.
function M.items(root, ids)
  local _, by_id = threads(root)
  local items, paths = {}, {}
  for _, id in ipairs(ids) do
    if by_id[id] then
      items[#items + 1], paths[id] = thread_item(by_id[id]), by_id[id].first.path
    end
  end
  return items, paths
end

function M.reply(root, id, text)
  apply(root, { op = "add", comment = { in_reply_to = id, text = text } })
end

function M.resolve(root, id, resolved)
  apply(root, { op = "set", id = id, fields = { resolved = resolved } })
end

-- Whose turn the open threads are, in the working trees of `dirs`.
function M.waiting(dirs)
  return rex.json.decode(dffy("/", { "comments", "waiting", "--", unpack(dirs) })).trees
end

-- Hands a thread to a session that listens in the working tree at `root`, to
-- have it fixed: the one called `to`, or the one it's clear is meant. Gives
-- what dffy says, or nil and why it went to none.
function M.send(root, id, to)
  local ok, said = pcall(dffy, root, { "comments", "send", "--fix", id, to and "--to=" .. to })
  if ok then return said end
  return nil, said
end

-- The sessions that listen in the working tree at `root` which `to` can name,
-- and whether any listens there.
function M.sessions(root)
  local found, listed = {}, dffy(root, { "comments", "send", "--list" })
  for line in listed:gmatch("[^\n]+") do
    local key, title = line:match("^(%S+)%s+(.*)$")
    if key and key ~= "-" then found[#found + 1] = { id = key, title = title } end
  end
  return found, listed ~= ""
end

function M.setup(opts)
  M.bin = opts.bin

  -- Rex before 1.1 has no blocks of others.
  if rex.plugin then
    rex.plugin{ name = "dffy", module = "plugins.dffy.block", settings = { bin = M.bin } }

    rex.action{
      category = "Dffy",
      name = "dffy_block",
      title = "Dffy: Show Review Block",
      description = "Show the session's agents and the review threads that wait for you, "
        .. "in a pane that follows them.",
      run = function(ctx)
        local block_id = review_block()
        if not block_id then
          open_block(ctx, (repository(ctx)))
          return
        end
        local _, err = rex.session.focus_block{ block_id = block_id }
        if err ~= nil then error(err, 0) end
      end,
    }
  end

  rex.action{
    category = "Dffy",
    name = "dffy_toggle",
    title = "Dffy: Toggle",
    description = "Show dffy on the repository's uncommitted changes in a floating "
      .. "pane, which follows you between tabs, or minimize it when it has focus.",
    run = function(ctx)
      local all, focused = windows(ctx)
      if floated(focused) then return set_layer(focused, "minimized") end
      local root = repository(ctx)
      for _, window in ipairs(all) do
        for _, layer in ipairs(window.layers) do
          local block_id = floated(layer)
          if block_id and pane_directory(block_id) == root then
            return summon(all[1], window, layer)
          end
        end
      end
      float(all[1], { command = command({ "--watch" }), cwd = root }, LABEL, true)
    end,
  }

  rex.action{
    category = "Dffy",
    name = "dffy_review",
    title = "Dffy: Review Changes",
    description = "Open dffy in a split on the repository's uncommitted changes, "
      .. "refreshing as files change.",
    run = function(ctx)
      local root, at = repository(ctx)
      beside(at, root, { "--watch" })
    end,
  }

  rex.action{
    category = "Dffy",
    name = "dffy_review_branch",
    title = "Dffy: Review This Branch",
    description = "Open dffy in a split on what the branch changed since it left "
      .. "the default branch, uncommitted changes included.",
    run = function(ctx)
      local root, at = repository(ctx)
      local base = default_base(root)
      if not base then
        error("dffy: no default branch to compare with: origin/HEAD isn't set "
          .. "and there's no main", 0)
      end
      beside(at, root, { "diff", "--watch", "--merge-base", base })
    end,
  }

  rex.action{
    category = "Dffy",
    name = "dffy_since_checkpoint",
    title = "Dffy: Since Checkpoint",
    description = "Open dffy in a split on what changed since the latest checkpoint.",
    run = function(ctx)
      local root, at = repository(ctx)
      -- Fails without a checkpoint, before the split that would close on
      -- the same error.
      dffy(root, { "diff", "--since-checkpoint", "--name-only" })
      beside(at, root, { "diff", "--watch", "--since-checkpoint" })
    end,
  }

  rex.action{
    category = "Dffy",
    name = "dffy_review_with_agent",
    title = "Dffy: Review with Agent…",
    description = "Pick a coding agent to review the repository's uncommitted changes "
      .. "in a split, without its tools that edit files. What it finds shows in dffy.",
    run = function(ctx)
      local root, at = repository(ctx)
      local items = reviewers(root)
      for _, item in ipairs(items) do item.icon = "person" end
      local name = rex.ui.pick{
        title = "Review with Agent", placeholder = "Filter agents", items = items,
      }
      if name == nil then return end
      local all, dirs = agents(), {}
      for _, agent in ipairs(all) do
        dirs[agent.dir or ""] = agent.dir ~= nil
          and git(agent.dir, { "rev-parse", "--show-toplevel" }) == root
      end
      local busy = writer(all, dirs)
      -- An action can't wait, but the Review block can.
      if busy and rex.plugin then
        local when = rex.ui.pick{
          title = busy .. " is still at work here",
          placeholder = "Code may change as it's reviewed",
          items = {
            { id = "later", title = "Review when " .. busy .. " stops", icon = "clock" },
            { id = "now", title = "Review now", icon = "person" },
          },
        }
        if when == nil then return end
        if when == "later" then
          local block_id = review_block() or open_block(ctx, root)
          local _, err = rex.block.call(BLOCK, "review_later", {
            block_id = block_id, root = root, with = name,
          })
          if err ~= nil then error(err, 0) end
          return
        end
      end
      review(at, root, name)
    end,
  }

  if opts.review then
    rex.action{
      category = "Dffy",
      name = "dffy_reviews",
      title = "Dffy: " .. opts.review.title .. "…",
      description = "Open dffy " .. opts.review.command .. " in a split, which lists "
        .. "them through the review plugin.",
      run = function(ctx)
        local root, at = repository(ctx)
        beside(at, root, { opts.review.command })
      end,
    }
  end

  rex.action{
    category = "Dffy",
    name = "dffy_checkpoint",
    title = "Dffy: Take Checkpoint",
    description = "Take a checkpoint of the working tree, for Since Checkpoint "
      .. "to show only what changes after it.",
    run = function(ctx)
      local root = repository(ctx)
      local number = trim(dffy(root, { "checkpoint" }))
      return { checkpoint = tonumber(number) }
    end,
  }

  rex.action{
    category = "Dffy",
    name = "dffy_goto_file",
    title = "Dffy: Go to File…",
    description = "Pick a changed file and show it in the dffy viewer running "
      .. "in the repository, or in a new one in a split.",
    run = function(ctx)
      local root, at = repository(ctx)
      local items = {}
      for _, file in ipairs(changed(root, { "--json", "--name-status" })) do
        if #items < MAX_ITEMS then
          items[#items + 1] = {
            id = file.path, icon = "document", detail = LETTERS[file.status],
          }
        end
      end
      if #items == 0 then error("dffy: no changes in " .. root, 0) end
      local path = rex.ui.pick{
        title = "Go to File", placeholder = "Filter changed files", items = items,
      }
      if path == nil then return end
      -- One that shows another diff may not have the file.
      if not drive(at, root, { "open", "--", path }) then
        beside(at, root, { "--watch", "--goto=" .. path })
      end
    end,
  }

  rex.action{
    category = "Dffy",
    name = "dffy_goto_thread",
    title = "Dffy: Go to Thread…",
    description = "Pick a review thread of the current branch and show it in the "
      .. "dffy viewer running in the repository, or in a new one in a split.",
    run = function(ctx)
      local root, at = repository(ctx)
      local items = {}
      local found, by_id = threads(root)
      for _, thread in ipairs(found) do
        if #items < MAX_ITEMS then
          items[#items + 1] = thread_item(thread, thread.first.resolved and "resolved" or "open")
        end
      end
      if #items == 0 then error("dffy: no review threads on this branch", 0) end
      local id = rex.ui.pick{
        title = "Go to Thread", placeholder = "Filter threads", items = items,
      }
      if id == nil then return end
      show_thread(at, root, id, by_id[id].first.path)
    end,
  }

  rex.action{
    category = "Dffy",
    name = "dffy_threads",
    title = "Dffy: Open Threads…",
    description = "Go through the current branch's open review threads: show one, "
      .. "reply to it or resolve it.",
    run = function(ctx)
      local root, at = repository(ctx)
      local changed = false
      while true do
        local found, by_id = threads(root)
        local items = {}
        for _, thread in ipairs(found) do
          if not thread.first.resolved and #items < MAX_ITEMS then
            local n = thread.replies
            local replies = n == 1 and "1 reply" or n > 1 and n .. " replies" or nil
            items[#items + 1] = thread_item(thread, replies)
          end
        end
        if #items == 0 then
          if changed then return end
          error("dffy: no open review threads on this branch", 0)
        end
        local id = rex.ui.pick{
          title = "Open Threads", placeholder = "Filter threads", items = items,
        }
        if id == nil then return end

        local thread = by_id[id]
        local about = thread_item(thread)
        local author = thread.last.author
        local choice, why = rex.ui.pick{
          title = about.title or about.subtitle,
          placeholder = about.subtitle,
          items = {
            { id = "show", title = "Go to", icon = "code" },
            {
              id = "reply", title = "Reply…", icon = "person",
              subtitle = (author ~= "" and author or "you") .. ": "
                .. first_line(thread.last.text),
            },
            { id = "resolve", title = "Resolve", icon = "tag" },
          },
        }
        if choice == "show" then
          show_thread(at, root, id, thread.first.path)
          return
        elseif choice == "reply" then
          local text = rex.ui.input{
            title = "Reply", placeholder = about.title, confirm = "Reply",
          }
          if text and trim(text) ~= "" then
            M.reply(root, id, text)
            changed = true
          end
        elseif choice == "resolve" then
          M.resolve(root, id, true)
          changed = true
        -- Cancelling goes back to the threads.
        elseif why ~= "cancelled" then
          return
        end
      end
    end,
  }
end

return M
