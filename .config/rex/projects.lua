local terminal = "com.superlogical.terminal"
local state_dir = (os.getenv("XDG_STATE_HOME") or os.getenv("HOME") .. "/.local/state") .. "/rex"
local state_file = state_dir .. "/projects.json"

-- Rex exposes only the session ID and its editable label in session.list.
local function read_projects()
  local file, err, code = io.open(state_file, "r")
  if not file then
    assert(code == 2 or err:find("no such file", 1, true), err)
    return {}
  end
  local contents = file:read("*a")
  file:close()
  return assert(rex.json.decode(contents))
end

local function save_projects(projects, exec)
  exec({ "mkdir", "-p", state_dir })
  local tmp = state_file .. ".tmp"
  local file = assert(io.open(tmp, "w"))
  assert(file:write(assert(rex.json.encode(projects))))
  assert(file:close())
  assert(os.rename(tmp, state_file))
end

local function open_project(path, full_label, exec)
  local label = full_label:gsub("^github%.com/", "")
  local saved = read_projects()
  local active = {}
  local id
  for _, session in ipairs(assert(rex.call("session.list")).sessions or {}) do
    local root = saved[session.session_id]
    active[session.session_id] = root
    if root == path then
      id = session.session_id
    elseif not root and not id and (session.label == label or session.label == full_label) then
      -- Adopt sessions created by the original ghq picker.
      id = session.session_id
    end
  end
  if not id then
    local layout = rex.layout.block({ flavor = terminal .. ".shell", options = { cwd = path } })
    -- Long branch names may exceed Rex's session label limit.
    if #label > 128 then
      label = nil
    end
    id = assert(rex.call("session.create", { label = label, initial_windows = { { layout = layout } } })).session_id
  end
  if not active[id] then
    active[id] = path
    save_projects(active, exec)
  end
  rex.client.queue("session.select", { session_id = id })
end

local function repo_label(path)
  return path:match("[^/]+/[^/]+/[^/]+$") or path
end

local function worktrees(cwd, exec)
  local raw = exec({ "git", "worktree", "list", "--porcelain", "-z" }, { cwd = cwd })
  local items = {}
  for record in raw:gmatch("(.-)%z%z") do
    local path = record:match("^worktree ([^%z]+)")
    if path and not record:find("%zprunable") and not record:find("%zbare") then
      local branch = record:match("%zbranch refs/heads/([^%z]+)")
      local title = branch or ("Detached " .. record:match("%zHEAD (%x+)"):sub(1, 8))
      table.insert(items, { id = path, title = title, subtitle = path })
    end
  end
  return items
end

local function setup(pick, exec)
  rex.action({
    name = "repository_picker",
    title = "Switch Repository",
    run = function()
      local items = {}
      for path in exec({ "ghq", "list", "--full-path" }):gmatch("[^\n]+") do
        table.insert(items, { id = path, title = path:match("[^/]+$"), subtitle = path, icon = "folder" })
      end
      local path = pick("Switch Repository", items)
      if path then
        open_project(path, repo_label(path), exec)
      end
    end,
  })
  rex.bind("ctrl+a>g", "repository_picker")

  local function switch_worktree(create)
    local process = assert(rex.block.call(terminal, "process", {}))
    local cwd = assert((process.foreground or process.child).cwd, "No working directory")
    local branch
    if create then
      local reason, detail
      branch, reason, detail =
        rex.ui.input({ title = "Create Worktree", placeholder = "feature/...", confirm = "Create" })
      if not branch and reason == "cancelled" then
        return
      end
      assert(branch, detail or reason)
      local valid = assert(rex.exec({ "git", "check-ref-format", "refs/heads/" .. branch }, { cwd = cwd }))
      assert(valid.ok and not branch:match("^%-"), "Invalid branch name")
      exec({ "git", "ws", "new", branch, "--no-init" }, { cwd = cwd })
    end
    local items = worktrees(cwd, exec)
    local path
    if not create then
      path = pick("Switch Worktree", items)
      if not path then
        return
      end
    end
    for index, item in ipairs(items) do
      if (create and item.title == branch) or item.id == path then
        local label = repo_label(items[1].id)
        if index > 1 then
          label = label .. "@" .. item.title
        end
        open_project(item.id, label, exec)
        return
      end
    end
    error("Worktree not found")
  end

  rex.action({
    name = "worktree_picker",
    title = "Switch Worktree",
    run = function()
      switch_worktree(false)
    end,
  })
  rex.action({
    name = "new_worktree",
    title = "Create Worktree",
    run = function()
      switch_worktree(true)
    end,
  })
  rex.bind("ctrl+a>b", "worktree_picker")
  rex.bind("ctrl+a>shift+b", "new_worktree")
end

return { setup = setup }
