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

local function open_project(path, full_label, exec, layout)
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
  if id and layout then
    assert(rex.call("session.new_window", { session_id = id, layout = layout }))
  elseif not id then
    layout = layout or rex.layout.block({ flavor = terminal .. ".shell", options = { cwd = path } })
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

  local function open_worktree(root, path, branch, layout)
    local label = repo_label(root)
    if path ~= root then
      label = label .. "@" .. branch
    end
    open_project(path, label, exec, layout)
  end
  local cleanup = require("cleanup")
  require("worktrunk").setup(pick, exec, open_worktree, function(cwd)
    cleanup.run(cwd, pick, exec, read_projects, save_projects)
  end)
end

return { setup = setup }
