-- dffy's Review block: the agents in its Rex session and what each is doing,
-- and the review threads that wait for the user. `dffy rex install` writes it
-- beside the actions, whose setup loads it as a plugin of Rex's, a process of
-- its own. Which threads wait, and for whom, is `dffy comments waiting`'s to
-- say. This draws that, and hands what's selected to dffy or to an agent.

local actions = require("plugins.dffy.init")
actions.bin = rex.settings.bin

local NAME = "dev.dffy.review"

local style = rex.tui.style
local head = style{ dim = true, bold = true }
local dim = style{ dim = true }
local bold = style{ bold = true }
local bad = style{ fg = "red" }
local good = style{ fg = "green" }
local warm = style{ fg = "yellow" }
local cool = style{ fg = "cyan" }
-- Left of the row selected, whose own colors stay as they are.
local bar = style{ fg = "blue" }("▌")

-- How its reviewer knows of a finding, as the viewer says it.
local KNOWN = { ran = " ran it", traced = " traced it", suspects = " suspects it" }

-- The words of others on one line, with nothing that moves the cursor.
local function clean(words)
  return (tostring(words or ""):gsub("%c+", " "))
end

local function base(path)
  return path:match("[^/]+$") or path
end

-- What an agent that was handed a thread says first, as dffy asks it to.
local OUTCOMES = {
  { "Fixed, with a test", good }, { "Fixed", good }, { "Not so", warm }, { "Couldn't tell", warm },
}

-- What fits of some words in `width`.
local function fit(words, width)
  return rex.text.truncate(words, math.max(1, width), "…")
end

-- An answer's first line, its outcome in a color of its own.
local function answer(words)
  for _, outcome in ipairs(OUTCOMES) do
    local starts = outcome[1]
    if words:sub(1, #starts) == starts then
      return outcome[2](starts), dim(words:sub(#starts + 1))
    end
  end
  return dim(words)
end

-- How an agent's state looks: its mark, its color and the word for it.
local STATES = {
  blocked = { "●", warm, "needs you" }, working = { "◐", cool, "working" },
  error = { "●", bad, "failed" }, done = { "●", good, "done" },
}

local function agent_row(of, width)
  local state = STATES[of.state] or { "○", dim, clean(of.state) }
  local mark, color, word = unpack(state)
  local says, look = of.says, dim
  if of.state == "blocked" and of.waits_for then
    says, look = of.waits_for, warm
  elseif of.reviewer then
    says = nil
  end
  says = clean(says)
  return {
    key = "agent:" .. of.block_id, agent = of, edge = word ~= "" and color(word) or nil,
    { color(mark), " ", bold(clean(of.name)), dim(of.reviewer and " · reviewer" or "") },
    says ~= "" and { "  ", look(fit(says, width - 2)) } or nil,
  }
end

local function thread_row(tree, of, width)
  local check = of.finding and of.finding.check
  local color = (check == "wrong" or check == "unsafe") and warm or cool
  check = check and clean(check) .. "  " or ""
  local place = clean(base(of.path)) .. (of.line and string.format(":%d", of.line) or "")
  local about = place .. " · "
  local second
  if of.turn == "sent" then
    second = { dim(fit(about .. "with " .. clean(of.sent.to), width)) }
  elseif of.turn == "answered" then
    about = about .. clean(of.last.author) .. ": "
    second = { dim(about), answer(fit(clean(of.last.says), width - rex.text.width(about))) }
  else
    local known = of.finding and KNOWN[of.finding.known] or ""
    second = { dim(fit(about .. clean(of.author) .. known, width)) }
  end
  return {
    key = "thread:" .. of.id, thread = of, tree = tree,
    { color(check), fit(clean(of.says), width - rex.text.width(check)) }, second,
  }
end

-- All that's said in a thread's first comment and its last, in lines of at
-- most `width`.
local function whole(of, width)
  local out = {}
  local function add(words, look)
    for line in (words:gsub("%s+$", "") .. "\n"):gmatch("(.-)\r?\n") do
      local parts = line ~= "" and rex.text.wrap(clean(line), width) or { "" }
      for _, part in ipairs(parts) do out[#out + 1] = { look and look(part) or part } end
    end
  end
  add(of.path .. (of.line and string.format(":%d", of.line) or ""), dim)
  add(of.text)
  -- The same comment where nobody answered.
  if of.last.author ~= of.author or of.last.text ~= of.text then
    out[#out + 1] = {}
    add(of.last.author ~= "" and of.last.author or "you", head)
    add(of.last.text)
  end
  return out
end

-- What the block shows, from the top: rows of one or two lines, of which
-- those with a `key` can be selected, and have room for the bar on their left.
-- The key stays a row's own as others come and go above it. What's in `edge`
-- is at the right end of the first line.
local function list(cache)
  local out = {}
  -- A draw that finds another width lists again.
  local width = (cache.width or 80) - 2
  local function add(row) out[#out + 1] = row end
  local function title(words, count)
    if #out > 0 then add{ {} } end
    add{ { head(clean(words)), dim(count and "  " .. count or "") } }
  end

  if cache.choice then
    title(cache.choice.title)
    for _, item in ipairs(cache.choice.items) do
      add{
        key = "choice:" .. item.id, item = item,
        { fit(clean(item.title), width) },
        item.subtitle and { dim(fit(clean(item.subtitle), width)) },
      }
    end
    return out
  end

  -- The agents in `tree`, or in no working tree.
  local function agents(tree)
    local waits = tree and cache.pending[tree.root]
    local here = {}
    for _, of in ipairs(cache.agents) do
      if cache.tree_of[of.dir or ""] == tree then here[#here + 1] = agent_row(of, width) end
    end
    if waits then
      here[#here + 1] = {
        { dim("  ○ "), bold(clean(waits)), "  ", dim("reviews when the others stop") },
      }
    end
    if #here > 0 then title(tree and "AGENTS" or "AGENTS ELSEWHERE") end
    for _, row in ipairs(here) do add(row) end
  end

  for _, tree in ipairs(cache.trees) do
    if #cache.trees > 1 then
      title(base(tree.root), clean(tree.branch))
    end
    agents(tree)
    local by_turn = { answered = {}, new = {}, sent = {} }
    for _, of in ipairs(tree.threads) do
      local rows = by_turn[of.turn]
      rows[#rows + 1] = thread_row(tree, of, width)
    end
    local function threads(words, rows)
      if #rows > 0 then title(words, #rows) end
      for _, row in ipairs(rows) do add(row) end
    end
    threads("ANSWERED", by_turn.answered)
    threads("NEW", by_turn.new)
    if tree.error or #by_turn.answered + #by_turn.new == 0 then
      title("THREADS")
      local reviewing = {}
      for _, of in ipairs(cache.agents) do
        if of.reviewer and of.state == "working" and cache.tree_of[of.dir or ""] == tree then
          reviewing[#reviewing + 1] = clean(of.name) .. " is reviewing"
        end
      end
      local none = #reviewing > 0 and table.concat(reviewing, ", ") or "nothing waits for you"
      add{ { tree.error and bad(clean(tree.error)) or dim(none) } }
    end
    threads("WITH AN AGENT", by_turn.sent)
    local others = #tree.others
    if others > 0 then
      add{ {} }
      add{
        key = "others:" .. tree.root, others = tree.others, tree = tree,
        { dim(others == 1 and "1 other open thread" or others .. " other open threads") },
      }
    end
  end
  agents(nil)
  if #cache.agents == 0 then
    add{ {} }
    add{ { dim("no agent here reports its state") } }
  end
  return out
end

-- The rows as they are now, with the one selected found again: when it's
-- gone, the one that took its place. Until the user does something, it's the
-- first thread.
local function arrange(self)
  local cache = self.cache
  cache.rows = list(cache)
  local same, before, first, thread
  for i, row in ipairs(cache.rows) do
    if row.key then
      first = first or i
      thread = thread or row.thread and i
      if row.key == cache.key then same = i end
      if i <= (cache.at or 0) then before = i end
    end
  end
  if same and (cache.chosen or cache.rows[same].thread) then
    cache.at = same
  else
    cache.at = cache.chosen and before or thread or first
  end
  cache.key = cache.at and cache.rows[cache.at].key
  self:redraw()
end

-- On to the selectable row after the one selected, or `by` -1 the one before.
local function move(self, by)
  local cache = self.cache
  local at = (cache.at or 0) + by
  while cache.rows[at] and not cache.rows[at].key do at = at + by end
  if cache.rows[at] then cache.at, cache.key = at, cache.rows[at].key end
end

local function say(self, words, failed)
  self.cache.said = { text = clean(words), failed = failed }
  self:redraw()
end

-- Runs `fn`, and says what it failed on.
local function trying(self, fn)
  local ok, why = pcall(fn)
  if not ok then say(self, why, true) end
end

local function selected(self)
  return self.cache.rows[self.cache.at or 0] or {}
end

-- The working tree of the row selected, or of the one a choice was made on.
local function selected_tree(self)
  local cache, row = self.cache, selected(self)
  if cache.choice then return cache.choice.tree end
  return row.tree or row.agent and cache.tree_of[row.agent.dir or ""] or cache.trees[1]
end

-- Has the user pick one of `items` in the block, and gives its id to `fn`.
-- Rex's own list would hold the block up until they answer.
local function choose(self, title, items, fn)
  local cache = self.cache
  cache.choice = {
    title = title, items = items, fn = fn,
    key = cache.key, at = cache.at, tree = selected_tree(self),
  }
  cache.key, cache.at = nil, nil
  arrange(self)
end

-- Back from the choice to the row it was made on, which the next key is for.
local function unchoose(self)
  local cache = self.cache
  local choice = cache.choice
  cache.choice, cache.key, cache.at = nil, choice.key, choice.at
  arrange(self)
  return choice
end

-- Where the viewer opens, so that the agents keep their panes: below or beside
-- one that's in the block's tab, else between the block and all that's right
-- of it, at the full height. Nil where the user moved the block elsewhere.
local function for_viewer(self)
  local _, layer = actions.windows({ block_id = self.id })
  for _, block in ipairs(layer.blocks or {}) do
    if actions.is_viewer(block) then
      return { block_id = block.block_id }, { below = actions.narrow(block.block_id) }
    end
  end
  local split = layer.kind == "tiled" and layer.layout and layer.layout.split
  if not split or split.direction ~= "horizontal" or split.before.block_id ~= self.id then return end
  local rest = split.after
  local columns = (self.cache.width or 0) * rest.rect[3] / split.before.rect[3]
  return { block_id = self.id }, {
    before = rest.block_id or rest.split.split_id, ratio = 0.6,
    -- Side by side, an agent would have under 40 columns.
    below = columns < 100,
  }
end

-- Where the agents dffy starts open: beside an agent in `tree` that's in the
-- block's own tab, else beside any terminal there, and with neither beside
-- the block.
local function beside(self, tree)
  local terminal
  local in_tab = {}
  for _, layer in ipairs(actions.windows({ block_id = self.id })[1].layers or {}) do
    -- A floating pane may be minimized, with all that's split from it.
    for _, block in ipairs(layer.kind == "tiled" and layer.blocks or {}) do
      in_tab[block.block_id] = true
      if block.creator_name ~= NAME then terminal = terminal or block.block_id end
    end
  end
  for _, of in ipairs(self.cache.agents) do
    local its = self.cache.tree_of[of.dir or ""]
    if in_tab[of.block_id] and its and its.root == tree.root then
      return { block_id = of.block_id }
    end
  end
  return { block_id = terminal or self.id }
end

-- The agent that's at work in `tree`, whose change a review would read
-- half-made.
local function writer(cache, tree)
  local dirs = {}
  for dir, of in pairs(cache.tree_of) do dirs[dir] = of.root == tree.root end
  return actions.writer(cache.agents, dirs)
end

local read_agents

-- Starts an agent on a review of `tree`, without taking the focus with
-- `behind`.
local function start_review(self, tree, name, behind)
  actions.review(beside(self, tree), tree.root, name, behind)
  -- By then its pane runs something, whose directory says which tree it's in.
  self:after(1, read_agents)
end

-- Starts the reviews that waited for the agents in their trees to stop, where
-- they have. The user is at something else by then, so it takes no focus.
local function start_waiting(self)
  local cache = self.cache
  for _, tree in ipairs(cache.trees) do
    local name = cache.pending[tree.root]
    if name and not writer(cache, tree) then
      cache.pending[tree.root] = nil
      trying(self, function() start_review(self, tree, name, true) end)
    end
  end
end

-- When the files that the threads come from last changed.
local function stamps(cache)
  local all = {}
  for _, tree in ipairs(cache.trees) do
    for _, path in ipairs(tree.watch) do
      local file = rex.fs.stat(path)
      all[#all + 1] = file and string.format("%.6f:%d", file.mtime, file.size) or "-"
    end
  end
  return table.concat(all, " ")
end

-- The directories whose working trees are shown: the one the block was
-- opened on, the agents', and those with a review that waits, which would be
-- forgotten once the agent it waits for is gone.
local function directories(self)
  local out, seen = {}, {}
  local function add(dir)
    if dir and not seen[dir] then
      seen[dir] = true
      out[#out + 1] = dir
    end
  end
  add((self.options or {}).dir)
  for _, of in ipairs(self.cache.agents) do add(of.dir) end
  for root in pairs(self.cache.pending) do add(root) end
  return out
end

local function read_threads(self)
  local cache, dirs = self.cache, directories(self)
  -- Left empty by a failure, so the next look at the agents asks again.
  cache.asked = nil
  -- From before dffy reads the files, so that what's written meanwhile is a
  -- change to the next look.
  cache.stamps = stamps(cache)
  cache.trees, cache.tree_of = {}, {}
  trying(self, function()
    -- Of no directory, dffy would take the one it runs in.
    if #dirs > 0 then cache.trees = actions.waiting(dirs) end
    for _, tree in ipairs(cache.trees) do
      for _, dir in ipairs(tree.dirs) do cache.tree_of[dir] = tree end
    end
    cache.asked = table.concat(dirs, "\n")
  end)
  arrange(self)
end

function read_agents(self)
  trying(self, function()
    self.cache.agents = actions.agents()
    if table.concat(directories(self), "\n") ~= self.cache.asked then read_threads(self) end
    start_waiting(self)
    arrange(self)
  end)
end

-- Rex gives a block no way to be told of a change to a file, and stops what it
-- leaves running, so the files are looked at once a second. dffy runs only
-- when one changed.
local function look(self)
  if stamps(self.cache) ~= self.cache.stamps then read_threads(self) end
end

local function start(self)
  local cache = self.cache
  if cache.timer then return end
  cache.agents, cache.trees, cache.tree_of, cache.pending = {}, {}, {}, {}
  cache.rows, cache.viewers = {}, {}
  cache.timer = self:every(1, look)
  self:after(0, read_agents)
end

-- Hands the thread of `row` to the session called `to`, or to the one that's
-- meant. What it failed on is said after `kept`.
local function send(self, row, to, kept)
  local said, why = actions.send(row.tree.root, row.thread.id, to)
  if said then
    say(self, said)
    return read_threads(self)
  end
  local sessions, any = actions.sessions(row.tree.root)
  why = (kept or "") .. why:gsub("^error: ", "")
  if not any then why = why .. ". In dffy, which enter opens, f starts an agent" end
  if to or #sessions < 2 then return say(self, why, true) end
  choose(self, "SEND TO", sessions, function(key) send(self, row, key, kept) end)
end

-- A floating Review block would cover the agent or diff we just focused.
local function minimize(self)
  local _, layer = actions.windows({ block_id = self.id })
  if layer.kind == "floating" and #layer.blocks == 1 then
    assert(rex.session.set_layer_state{ layer_id = layer.layer_id, state = "minimized" })
  end
end

-- Has `fn` show something of `tree` in the viewer, given where one opens, and
-- keeps its pane, to come back from when the user quits it.
local function view(self, tree, fn)
  local at, how = for_viewer(self)
  local pane = fn(at or beside(self, tree), how)
  if pane then
    self.cache.viewers[pane] = true
    minimize(self)
  end
end

local function diff(self)
  local tree = selected_tree(self)
  if self.cache.choice then return end
  if not tree then return say(self, "no working tree to show here", true) end
  view(self, tree, function(at, how) return actions.show_changes(at, tree.root, how) end)
end

local function open(self)
  local row = selected(self)
  if row.item then
    unchoose(self).fn(row.item.id)
  elseif row.agent then
    local _, err = rex.session.focus_block{ block_id = row.agent.block_id }
    if err ~= nil then error(err, 0) end
    minimize(self)
  elseif row.tree then
    local function show(id, path)
      view(self, row.tree, function(at, how)
        return actions.show_thread(at, row.tree.root, id, path, how)
      end)
    end
    if row.thread then return show(row.thread.id, row.thread.path) end
    local items, paths = actions.items(row.tree.root, row.others)
    choose(self, "OTHER OPEN THREADS", items, function(id) show(id, paths[id]) end)
  end
end

local function resolve(self)
  local cache, row = self.cache, selected(self)
  if not row.thread then return end
  actions.resolve(row.tree.root, row.thread.id, true)
  cache.resolved = { root = row.tree.root, id = row.thread.id }
  read_threads(self)
  say(self, "resolved: u takes it back")
end

local function unresolve(self)
  local cache = self.cache
  local last = cache.resolved
  if not last then return end
  actions.resolve(last.root, last.id, false)
  cache.resolved = nil
  if not cache.choice then cache.key = "thread:" .. last.id end
  read_threads(self)
end

-- A reply is what the agent is to do next, so the thread goes to it.
local function reply(self, row, text)
  actions.reply(row.tree.root, row.thread.id, text)
  send(self, row, nil, "your reply is kept, but ")
  read_threads(self)
end

local function review(self)
  local cache = self.cache
  if cache.choice then return end
  local tree = selected_tree(self)
  if not tree then return say(self, "no working tree to review here", true) end
  local function begin(name)
    local busy = writer(cache, tree)
    if not busy then return start_review(self, tree, name) end
    choose(self, busy:upper() .. " IS STILL AT WORK", {
      { id = "later", title = "Review when " .. busy .. " stops" },
      { id = "now", title = "Review now", subtitle = "code may change as it's read" },
    }, function(when)
      if when == "now" then return start_review(self, tree, name) end
      cache.pending[tree.root] = name
      -- It may have stopped since.
      read_agents(self)
    end)
  end
  local items = actions.reviewers(tree.root)
  local waits = cache.pending[tree.root]
  if waits then
    table.insert(items, 1, { id = "", title = "Don't review with " .. waits .. " after all" })
  end
  choose(self, "WHO REVIEWS", items, function(name)
    cache.pending[tree.root] = nil
    if name ~= "" then return begin(name) end
    arrange(self)
  end)
end

local function hints(self)
  local row = selected(self)
  if row.item then
    return { { key = "enter", label = "pick" }, { key = "esc", label = "back" } }
  end
  local out = {}
  local function add(key, label) out[#out + 1] = { key = key, label = label } end
  if row.agent then
    add("enter", "go to " .. clean(row.agent.name))
    if self.cache.tree_of[row.agent.dir or ""] then add("d", "diff") end
  end
  if row.tree then add("enter", "open") end
  if row.thread then
    if row.thread.turn == "new" then add("f", "fix") end
    if row.thread.turn ~= "sent" then add("r", "reply") end
    add("x", "resolve")
  end
  if self.cache.more then add("ctrl+d", "more") end
  add("R", "review")
  return out
end

-- Draws the thread selected whole, below the list, where there's room for
-- both. Gives what's left for the list.
local function draw_thread(self, body, needed)
  local cache, of = self.cache, selected(self).thread
  cache.more = false
  if not of or body.height < 12 then return body end
  local lines = whole(of, math.max(1, body.width - 1))
  local room = math.max(math.floor(body.height / 2), body.height - needed - 1) - 1
  local count = math.min(#lines, room)
  if cache.read ~= cache.key then cache.read, cache.down = cache.key, 0 end
  cache.down = math.max(0, math.min(cache.down, #lines - count))
  cache.more = cache.down + count < #lines
  local rest, detail = body:cut_bottom(count + 1)
  detail:print(1, 1, dim(("─"):rep(body.width)))
  for i = 1, count do detail:print(1, i + 1, unpack(lines[cache.down + i])) end
  return rest
end

local function draw(self, frame)
  local cache = self.cache
  if not cache.timer then
    self:after(0, start)
    return
  end
  if cache.width ~= frame.width then
    cache.width = frame.width
    cache.rows = list(cache)
  end
  local function height(from, to)
    local sum = 0
    for i = from, to do sum = sum + (cache.rows[i][2] and 2 or 1) end
    return sum
  end

  local body, foot = frame:cut_bottom(1)
  if cache.said then
    local lines = rex.text.wrap(cache.said.text, math.max(1, frame.width))
    local count = math.min(#lines, 4)
    local words
    body, words = body:cut_bottom(count + 1)
    local color = cache.said.failed and bad or good
    for i = 1, count do words:print(1, i + 1, color(lines[i])) end
  end
  body = draw_thread(self, body, height(1, #cache.rows))
  foot:hints(hints(self))

  -- From the row at the top last time, moved only as far as it takes for the
  -- one selected to be whole, and to leave no room under the last that the
  -- rows above could fill. Before the first that can be there are titles.
  local top = math.max(1, math.min(cache.top or 1, #cache.rows))
  local at = cache.at or 1
  if at < top then top = at end
  while top > 1 and height(top - 1, #cache.rows) <= body.height do top = top - 1 end
  while top > 1 and not cache.rows[top - 1].key do top = top - 1 end
  while top < at and height(top, at) > body.height do top = top + 1 end
  cache.top = top

  cache.hits = {}
  local y = 1
  for i = top, #cache.rows do
    local row = cache.rows[i]
    for line = 1, row[2] and 2 or 1 do
      if y > body.height then return end
      local on = body:row(y)
      if i == cache.at then on:print(1, 1, bar) end
      on:print(row.key and 3 or 1, 1, unpack(row[line]))
      if line == 1 and row.edge then on:print_right(1, row.edge) end
      cache.hits[y] = i
      y = y + 1
    end
  end
end

-- What a key does, after what was said last is read.
local function on_key(fn)
  return function(self)
    self.cache.said, self.cache.chosen = nil, true
    if self.cache.timer then trying(self, function() fn(self) end) end
  end
end

rex.block_type{
  name = NAME .. ".pane",
  title = "Review",
  description = "The session's agents, and the review threads that wait for you.",
  create = start,
  draw = draw,
  key = function(self, event)
    local cache = self.cache
    cache.said, cache.chosen = nil, true
    if event.key == "j" or event.key == "down" then
      move(self, 1)
    elseif event.key == "k" or event.key == "up" then
      move(self, -1)
    elseif event.key == "ctrl+d" or event.key == "pagedown" then
      cache.down = (cache.down or 0) + 8
    elseif event.key == "ctrl+u" or event.key == "pageup" then
      cache.down = (cache.down or 0) - 8
    elseif event.key == "esc" and self.cache.choice then
      unchoose(self)
    end
  end,
  on = {
    mouse = function(self, event)
      local cache = self.cache
      cache.chosen = true
      if event.kind == "wheel" then
        move(self, (event.dy or 0) > 0 and 1 or -1)
      elseif event.kind == "press" then
        local at = (cache.hits or {})[event.y]
        if at and cache.rows[at].key then cache.at, cache.key = at, cache.rows[at].key end
      end
    end,
    focus = function(self, event)
      if event.focused and self.cache.timer then read_agents(self) end
    end,
    block_closed = function(self, event)
      local cache = self.cache
      -- The user quit it, and Rex would leave them in the pane beside it.
      if (cache.viewers or {})[event.block_id] then
        cache.viewers[event.block_id] = nil
        rex.session.focus_block{ block_id = self.id }
      end
      if cache.timer then read_agents(self) end
    end,
    ["terminal.program_status_changed"] = function(self)
      if self.cache.timer then read_agents(self) end
    end,
  },
  methods = {
    open = {
      title = "Open",
      description = "Show the thread selected in dffy, or go to the agent's pane.",
      keys = "enter",
      run = on_key(open),
    },
    diff = {
      title = "Show Changes",
      description = "Show the uncommitted changes of the working tree selected in dffy.",
      keys = "d",
      run = on_key(diff),
    },
    send = {
      title = "Have It Fixed",
      description = "Hand the thread selected to the agent's session that listens for them.",
      keys = "f",
      run = on_key(function(self)
        local row = selected(self)
        local of = row.thread
        if not of then return end
        if of.turn == "new" then return send(self, row) end
        if of.turn == "sent" then return say(self, "it's with " .. of.sent.to .. " already") end
        say(self, of.last.author .. " answered: r replies, and x resolves it")
      end),
    },
    reply = {
      title = "Reply…",
      description = "Reply in the thread selected, and hand it to the agent's session that "
        .. "listens for them.",
      keys = "r",
      run = function(self)
        local row = selected(self)
        local of = row.thread
        if not of or of.turn == "sent" then return end
        self.cache.chosen = true
        local text = self:input{ title = "Reply to " .. clean(of.last.author) .. ": " }
        if not text or not text:find("%S") then return end
        on_key(function() reply(self, row, text) end)(self)
      end,
    },
    resolve = {
      title = "Resolve",
      description = "Resolve the thread selected.",
      keys = "x",
      run = on_key(resolve),
    },
    unresolve = {
      title = "Take Back Resolve",
      description = "Open the thread resolved last again.",
      keys = "u",
      run = on_key(unresolve),
    },
    review = {
      title = "Review with Agent…",
      description = "Start an agent on a review of the working tree's changes.",
      -- To Rex, "R" is the same key as "r".
      keys = "shift+r",
      run = on_key(review),
    },
    place = {
      description = "The root of the working tree of the row selected, and the pane to "
        .. "open others beside.",
      run = function(self)
        local tree = self.cache.timer and selected_tree(self)
        return tree and { root = tree.root, block_id = beside(self, tree).block_id } or nil
      end,
    },
    review_later = {
      description = "Start an agent on a review of a working tree's changes once the "
        .. "agents at work there stop.",
      args = { root = "string", with = "string" },
      run = function(self, args)
        start(self)
        self.cache.pending[args.root] = args.with
        self:after(0, read_agents)
      end,
    },
  },
}
