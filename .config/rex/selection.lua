local terminal = "com.superlogical.terminal"

-- Keep only the recent part of long scrollbacks and skip a truncated first line.
local function recent_text()
  local screen = assert(rex.block.call(terminal, "format", { trim = true, unwrap = true, max_bytes = 256 * 1024 }))
  if not screen.id then
    return screen.content
  end
  local offset = math.max(0, screen.total - 128 * 1024)
  local tail =
    assert(rex.block.call(terminal, "blob_read", { id = screen.id, offset = offset, max_bytes = 960 * 1024 }))
  return offset == 0 and tail.data or tail.data:gsub("^[^\n]*\n", "")
end

local function candidates(text)
  local items, seen = {}, {}
  local function add(value)
    if not seen[value] and #items < 2000 then
      seen[value] = true
      table.insert(items, value)
    end
  end

  -- Prefer the latest matches and keep URLs intact.
  local lines = {}
  for line in text:gmatch("[^\n]+") do
    table.insert(lines, line)
  end
  for i = #lines, 1, -1 do
    for url in lines[i]:gmatch("https?://[^%s<>\"']+") do
      add((url:gsub("[.,;:]+$", "")))
    end
    for token in lines[i]:gmatch("[%w._-]+") do
      local value = token:match("^%W*(%w+[._-][%w._-]+)")
      if value then
        add(value)
      end
    end
    if #items == 2000 then
      break
    end
  end
  return items
end

local function setup(pick, exec)
  rex.action({
    name = "quick_select",
    title = "Quick Select and Copy",
    run = function()
      local selected = pick("Quick Select and Copy", candidates(recent_text()))
      if selected then
        exec({ "/usr/bin/pbcopy" }, { stdin = selected })
      end
    end,
  })
  rex.bind("ctrl+a>f", "quick_select")

  -- Ask the foreground fish reader to copy its last completed command.
  for key, sequence in pairs({ y = "\27[25~", ["shift+y"] = "\27[26~" }) do
    rex.bind("ctrl+a>" .. key, function()
      local process = assert(rex.block.call(terminal, "process", {}))
      assert(process.foreground and process.foreground.name == "fish", "Switch to a fish prompt first")
      assert(rex.block.call(terminal, "write", { data = sequence }))
      return true
    end)
  end
end

return { setup = setup }
