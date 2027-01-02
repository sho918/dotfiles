local terminal = "com.superlogical.terminal"

local function working_directory()
  local process = assert(rex.block.call(terminal, "process", {}))
  return assert((process.foreground or process.child).cwd, "No working directory")
end

local function command_layout(cwd, command, keep_open)
  return rex.layout.block({
    flavor = terminal .. ".shell",
    options = { cwd = cwd, command = command, exit = { on_completion = not keep_open } },
  })
end

local function input(options)
  local value, reason, detail = rex.ui.input(options)
  if not value and reason ~= "cancelled" then
    error(detail or reason)
  end
  return value
end

local function status(tree)
  local tags = {}
  if tree.current then
    table.insert(tags, "Current")
  elseif tree.previous then
    table.insert(tags, "Previous")
  end
  local changes = tree.changes
  if changes and changes.conflicted then
    table.insert(tags, "Conflict")
  elseif
    changes and (changes.staged or changes.modified or changes.deleted or changes.renamed or changes.untracked)
  then
    local diff = changes.diff
    if diff and diff.added + diff.deleted > 0 then
      table.insert(tags, "+" .. diff.added .. " −" .. diff.deleted)
    else
      table.insert(tags, "Modified")
    end
  end
  if tree.locked then
    table.insert(tags, "Locked")
  end
  return table.concat(tags, " · ")
end

local function setup(pick, exec, open, cleanup)
  local function json(cwd, argv)
    return assert(rex.json.decode(exec(argv, { cwd = cwd })))
  end

  local function root_of(cwd)
    return (exec({ "git", "rev-parse", "--show-toplevel" }, { cwd = cwd }):gsub("\n$", ""))
  end

  local function switch(cwd, target, base, command)
    if not target then
      return
    end
    if type(target) == "table" then
      target = target.text:gsub("^#(%d+)$", "pr:%1")
    end
    assert(target ~= "" and (target == "-" or not target:match("^%-")), "Invalid worktree target")
    local args = { "wt", "switch", "--no-cd", "--no-hooks", "--format=json" }
    if base then
      table.insert(args, "--create")
      table.insert(args, "--base=" .. base)
    end
    table.insert(args, target)
    local result = json(cwd, args)
    local root = exec({ "wt", "step", "eval", "{{ repo_path }}" }, { cwd = cwd }):gsub("\n$", "")
    local branch = result.branch
    if not branch then
      branch = "Detached " .. exec({ "git", "rev-parse", "--short=8", "HEAD" }, { cwd = result.path }):gsub("\n$", "")
    end
    open(root, result.path, branch, command and command_layout(result.path, command))
  end

  local function new_branch(cwd, base, suggested)
    local branch = input({
      title = base == "@" and "Create Worktree from Current HEAD" or "Create Worktree",
      placeholder = "feature/...",
      value = suggested,
      confirm = "Continue",
    })
    if not branch then
      return
    end
    local ref = "refs/heads/" .. branch
    local valid = assert(rex.exec({ "git", "check-ref-format", ref }, { cwd = cwd }))
    assert(valid.ok and not branch:match("^%-") and branch ~= "@", "Invalid branch name")
    local exists = assert(rex.exec({ "git", "show-ref", "--verify", "--quiet", ref }, { cwd = cwd }))
    return branch, not exists.ok and base or nil
  end

  local function branches(cwd)
    local data = json(cwd, { "wt", "list", "--format=json", "--minimal", "--branches", "--remotes" })
    local items, seen = {}, {}
    for _, row in ipairs(data.items) do
      local name = row.remote and (row.remote .. "/" .. row.branch) or row.branch
      if not row.worktree and not seen[name] then
        seen[name] = true
        table.insert(items, {
          id = name,
          title = name,
          icon = row.remote and "globe" or "branch",
          subtitle = row.head and row.head.subject,
          detail = row.remote and "Remote" or "Local",
        })
      end
    end
    switch(cwd, pick("Open Branch", items, { allow_other = true, placeholder = "Filter or enter a branch name" }))
  end

  local function github_item(cwd, kind)
    local label = kind == "pr" and "Pull Request" or "Issue"
    local fields = "number,title,author" .. (kind == "pr" and ",headRefName,isDraft" or "")
    local items = {}
    for _, item in ipairs(json(cwd, { "gh", kind, "list", "--limit", "100", "--json", fields })) do
      table.insert(items, {
        id = tostring(item.number),
        title = "#" .. item.number .. "  " .. item.title,
        subtitle = item.headRefName,
        detail = (item.isDraft and "Draft · " or "") .. (item.author and item.author.login or ""),
        icon = kind == "pr" and "branch" or "document",
      })
    end
    local choice = pick("Open " .. label, items, {
      allow_other = true,
      placeholder = "Filter or enter a number",
    })
    if type(choice) == "table" then
      choice = assert(choice.text:match("^#?(%d+)$"), "Enter a number")
    end
    return choice
  end

  local function pull_requests(cwd)
    local number = github_item(cwd, "pr")
    if number then
      switch(cwd, "pr:" .. number)
    end
  end

  local function preview(cwd)
    local items = {}
    for i, row in ipairs(json(cwd, { "wt", "step", "prune", "--dry-run", "--format=json" })) do
      table.insert(items, {
        id = tostring(i),
        title = row.branch or row.path,
        subtitle = row.reason .. " " .. row.target,
        detail = row.path and (row.branch_deleted and "Worktree + branch" or "Worktree") or "Branch",
      })
    end
    if #items == 0 then
      table.insert(items, "No cleanup candidates")
    end
    pick("Cleanup Preview · Nothing Will Be Deleted", items)
  end

  local function worktrees(cwd)
    local data = json(cwd, { "wt", "list", "--format=json" })
    local items = {}
    for _, row in ipairs(data.items) do
      local tree = row.worktree
      if tree and not tree.prunable then
        local item = {
          id = tree.path,
          title = row.branch or ("Detached " .. row.head.short_sha),
          subtitle = tree.path,
          detail = status(tree),
          icon = tree.main and "star" or "folder",
        }
        table.insert(items, tree.previous and not tree.current and 1 or #items + 1, item)
      end
    end
    table.insert(items, { id = "branches", title = "Open Branch…", detail = "Local / Remote", icon = "branch" })
    table.insert(items, { id = "prs", title = "Open Pull Request…", icon = "globe" })
    table.insert(items, { id = "new", title = "Create Worktree…", detail = data.repo.default_branch, icon = "plus" })
    table.insert(items, { id = "here", title = "Create Worktree from Current HEAD…", icon = "plus" })
    table.insert(items, { id = "preview", title = "Preview Cleanup…", icon = "document" })
    local choice = pick("Switch Worktree", items, {
      allow_other = true,
      placeholder = "Filter or enter a branch, #PR, ^ or -",
    })
    if choice == "branches" then
      branches(cwd)
    elseif choice == "prs" then
      pull_requests(cwd)
    elseif choice == "new" or choice == "here" then
      switch(cwd, new_branch(cwd, choice == "here" and "@" or "^"))
    elseif choice == "preview" then
      preview(cwd)
    else
      switch(cwd, choice)
    end
  end

  local function commit(cwd)
    local root = root_of(cwd)
    local commands = {
      cc = { "wt", "cc" },
      cce = { "wt", "cce" },
      single = { "wt", "step", "commit", "--stage=all" },
      preview = { "wt", "step", "commit", "--stage=all", "--dry-run" },
    }
    local choice = pick("Commit Changes · " .. root:match("[^/]+$"), {
      { id = "cc", title = "Auto Commit", detail = "Japanese", subtitle = "Split changes with Codex and Git Surgeon" },
      { id = "cce", title = "Auto Commit", detail = "English", subtitle = "Split changes with Codex and Git Surgeon" },
      {
        id = "single",
        title = "Single Commit",
        detail = "Japanese",
        subtitle = "All changes, including untracked files",
      },
      {
        id = "preview",
        title = "Preview Commit Message",
        detail = "Japanese",
        subtitle = "All changes · No staging or commit",
      },
    })
    if choice then
      assert(rex.session.new_window({ layout = command_layout(root, commands[choice], true) }))
    end
  end

  local function start_agent(cwd)
    local root = root_of(cwd)
    local choice = pick("Start Agent", {
      { id = "codex", title = "Codex", detail = "New Worktree", icon = "plus" },
      { id = "claude", title = "Claude Code", detail = "New Worktree", icon = "plus" },
      { id = "current-codex", title = "Codex", detail = "Current Worktree", icon = "terminal" },
      { id = "current-claude", title = "Claude Code", detail = "Current Worktree", icon = "terminal" },
      { id = "issue", title = "From GitHub Issue…", icon = "document" },
      { id = "pr", title = "From Pull Request…", icon = "branch" },
    })
    if not choice then
      return
    end
    local agent = choice:gsub("^current%-", "")
    local target, base, prompt
    if choice == "issue" or choice == "pr" then
      local number = github_item(root, choice)
      if not number then
        return
      end
      agent = pick("Choose Agent", { { id = "codex", title = "Codex" }, { id = "claude", title = "Claude Code" } })
      if not agent then
        return
      end
      if choice == "pr" then
        target = "pr:" .. number
        prompt = "Review GitHub pull request #" .. number .. "."
      else
        target, base = new_branch(root, "^", "issue-" .. number)
        prompt = "Work on GitHub issue #" .. number .. "."
      end
    elseif choice == agent then
      target, base = new_branch(root, "^")
    end
    if not target and not choice:match("^current%-") then
      return
    end
    -- Finish all prompts before creating a worktree or starting a process.
    prompt = input({
      title = "Start Agent · " .. (target or root),
      value = prompt,
      placeholder = "Optional instructions",
      confirm = "Start",
    })
    if not prompt then
      return
    end
    local command = prompt == "" and { agent } or { agent, "--", prompt }
    if target then
      switch(root, target, base, command)
    else
      assert(rex.session.new_window({ layout = command_layout(root, command) }))
    end
  end

  local function review(cwd)
    local root = root_of(cwd)
    local commands = {
      branch = { "wt", "step", "diff" },
      dffy_review = { "dffy", "--watch" },
      dffy_checkpoint = { "dffy", "checkpoint" },
      dffy_since_checkpoint = { "dffy", "--since-checkpoint" },
      dffy_reviews = { "dffy", "pr" },
      working = { "git", "diff" },
      staged = { "git", "diff", "--cached" },
      log = { "git", "log", "--oneline", "--decorate", "--graph", "-40" },
      nvim = { "nvim", "+CodeDiff" },
    }
    local choice = pick("Review Changes · " .. root:match("[^/]+$"), {
      { id = "branch", title = "Branch Diff", detail = "Since branching · All changes", icon = "branch" },
      { id = "working", title = "Working Changes", detail = "Unstaged", icon = "document" },
      { id = "staged", title = "Staged Changes", icon = "document" },
      { id = "dffy_review", title = "Watch Changes", detail = "Dffy · All uncommitted changes", icon = "document" },
      { id = "dffy_checkpoint", title = "Take Checkpoint", detail = "Dffy · Save the working tree", icon = "clock" },
      { id = "dffy_since_checkpoint", title = "Since Checkpoint", detail = "Dffy · Latest", icon = "clock" },
      { id = "log", title = "Recent Commits", icon = "clock" },
      { id = "dffy_reviews", title = "Review Pull Request", detail = "Dffy · GitHub", icon = "globe" },
      { id = "pr", title = "Open Pull Request", detail = "Browser", icon = "globe" },
      { id = "nvim", title = "Open in Neovim", detail = "CodeDiff", icon = "code" },
    })
    if choice == "pr" then
      exec({ "gh", "pr", "view", "--web" }, { cwd = root })
    elseif choice then
      local command = commands[choice]
      local keep_open = command[1] == "git" or command[1] == "wt" or choice == "dffy_checkpoint"
      assert(rex.session.new_window({ layout = command_layout(root, command, keep_open) }))
    end
  end

  local function action(key, name, title, run)
    rex.action({
      name = name,
      title = title,
      run = function()
        run(working_directory())
      end,
    })
    rex.bind("ctrl+a>" .. key, name)
  end

  action("b", "worktree_picker", "Switch Worktree", worktrees)
  action("shift+b", "new_worktree", "Create Worktree", function(cwd)
    switch(cwd, new_branch(cwd, "^"))
  end)
  action(".", "previous_worktree", "Previous Worktree", function(cwd)
    switch(cwd, "-")
  end)
  action("shift+p", "worktree_pr", "Open Pull Request in Worktree", pull_requests)
  action("shift+c", "commit_changes", "Commit Changes", commit)
  action("shift+a", "start_agent", "Start Agent", start_agent)
  action("d", "review_changes", "Review Changes", review)
  action("shift+d", "cleanup_worktrees", "Cleanup Worktrees", cleanup)
end

return { setup = setup }
