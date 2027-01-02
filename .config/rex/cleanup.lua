-- Only close a mapped session if every terminal has already exited.
local function finished(id)
  local result = rex.call("session.list_blocks", { session_id = id })
  if not result or not result.blocks or #result.blocks == 0 then
    return false
  end
  for _, block in ipairs(result.blocks) do
    if block.creator_name ~= "com.superlogical.terminal" then
      return false
    end
    local process = rex.block.call(block.creator_name, "process", { block_id = block.block_id })
    if not process or not process.last_exit or process.child or process.foreground then
      return false
    end
  end
  return true
end

local function candidates(cwd, exec, saved)
  local function json(argv)
    return assert(rex.json.decode(exec(argv, { cwd = cwd })))
  end
  local rows = json({ "wt", "step", "prune", "--dry-run", "--no-delete-branch", "--format=json" })
  if #rows == 0 then
    return {}
  end
  local trees = {}
  for _, row in ipairs(json({ "wt", "list", "--minimal", "--format=json" }).items) do
    local tree = row.worktree
    if tree and not (tree.current or tree.main or tree.locked or tree.prunable or tree.detached) then
      trees[tree.path] = row
    end
  end

  local sessions = {}
  for _, session in ipairs(assert(rex.call("session.list")).sessions or {}) do
    local path = saved[session.session_id]
    if path then
      -- Multiple sessions mapped to the same directory are ambiguous.
      sessions[path] = sessions[path] and true or session.session_id
    end
  end
  -- Include shells, background servers and editors outside managed Rex sessions.
  local uid = exec({ "id", "-u" }):match("^%d+")
  local dirs = exec({ "lsof", "-nP", "-a", "-u", assert(uid), "-d", "cwd", "-F0n" })
  assert(dirs:find("%zn/"), "Cannot check running processes")
  for dir in dirs:gmatch("%zn(/[^%z]*)%z") do
    while dir do
      trees[dir] = nil
      dir = dir:match("^(.+)/[^/]+$")
    end
  end

  local eligible = {}
  for _, row in ipairs(rows) do
    local tree = trees[row.path]
    local id = sessions[row.path]
    if
      row.kind == "worktree"
      and tree
      and tree.head
      and tree.branch == row.branch
      and (not id or (id ~= true and finished(id)))
    then
      eligible[row.path] = { branch = row.branch, sha = tree.head.sha, session = id }
    end
  end
  return eligible
end

local function run(cwd, pick, exec, read_projects, save_projects)
  local before = candidates(cwd, exec, read_projects())
  local items, by_path = {}, {}
  for path, row in pairs(before) do
    by_path[path] = {
      id = path,
      title = row.branch,
      subtitle = path,
      detail = row.session and "Close finished session" or "Keep branch",
      icon = "folder",
    }
    table.insert(items, by_path[path])
  end
  if #items == 0 then
    pick("Cleanup Worktrees", { "No inactive, integrated worktrees eligible for removal" })
    return
  end
  table.sort(items, function(a, b)
    return a.title < b.title
  end)
  local selected = pick("Cleanup Worktrees · Keep branches", items, { multiple = true, confirm = "Review" })
  if not selected or #selected == 0 then
    return
  end

  local confirm = {
    { id = "cancel", title = "Cancel" },
    {
      id = "remove",
      title = "Remove " .. #selected .. (#selected == 1 and " Worktree" or " Worktrees"),
      subtitle = "Includes ignored files. Local branches will be kept.",
    },
  }
  for _, path in ipairs(selected) do
    table.insert(confirm, by_path[path])
  end
  if pick("Confirm Removal", confirm) ~= "remove" then
    return
  end

  -- The user may have left either prompt open while the repository changed.
  local saved = read_projects()
  local after = candidates(cwd, exec, saved)
  local args = { "wt", "remove", "--foreground", "--no-delete-branch", "--no-hooks" }
  for _, path in ipairs(selected) do
    local old, new = before[path], after[path]
    assert(
      new and new.sha == old.sha and new.branch == old.branch and new.session == old.session,
      "Worktree changed or in use. Review again: " .. path
    )
    table.insert(args, path)
  end
  exec(args, { cwd = cwd })
  for _, path in ipairs(selected) do
    local id = after[path].session
    if id and finished(id) then
      assert(rex.call("session.destroy", { session_id = id }))
    end
  end
  local live = {}
  saved = read_projects()
  for _, session in ipairs(assert(rex.call("session.list")).sessions or {}) do
    live[session.session_id] = saved[session.session_id]
  end
  save_projects(live, exec)
end

return { run = run }
