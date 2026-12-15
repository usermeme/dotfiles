local terminal = "com.superlogical.terminal"
local prefix = "ctrl+b"

local function foreground_process(block_id)
  local processes = rex.block.call(terminal, "process", { block_id = block_id })
  return processes and processes.foreground
end

local function is_vim(program)
  local name = program:gsub("^g", ""):gsub("diff$", "")
  return name == "view" or name:match("^n?vim?x?$") ~= nil
end

local function runs_vim(block_id)
  local foreground = foreground_process(block_id)
  return foreground ~= nil and is_vim(foreground.name)
end

local function window_is_zoomed()
  local view = rex.session.view({})
  if not view then
    return false
  end
  for _, window in ipairs(view.windows or {}) do
    if window.window_id == view.active_window_id then
      return window.zoomed_block_id ~= nil
    end
  end
  return false
end

local function focus_pane(direction)
  if not window_is_zoomed() then
    rex.session.focus_direction({ direction = direction, wrap = true })
  end
end

local function navigate(direction)
  return function(ctx)
    if runs_vim(ctx.block_id) then
      return false
    end
    focus_pane(direction)
    return true
  end
end

rex.action({
  name = "focus_pane",
  title = "Focus Pane Unless Zoomed",
  args = { direction = "string" },
  run = function(_, args)
    focus_pane(args.direction)
  end,
})

local function pane_directory(block_id)
  local foreground = foreground_process(block_id)
  return foreground and foreground.cwd
end

local function shell_in(directory, initial_input)
  return rex.layout.block({
    flavor = "com.superlogical.terminal.shell",
    options = { cwd = directory, initial_input = initial_input },
  })
end

local function split(options)
  local ratio = options.anchor_share or 0.5
  local created, err = rex.session.new_split({
    anchor_id = options.anchor,
    direction = options.direction,
    side = "after",
    ratio = ratio,
    focus = options.focus ~= false,
    layout = options.layout,
  })
  if err ~= nil then
    error(err, 0)
  end
  return {
    direction = options.direction,
    before_block_id = options.anchor,
    after_block_id = created.block_ids[1],
    ratio = ratio,
  }
end

local function restore_after_autobalance(borders)
  rex.exec({ "sleep", "0.2" })
  for _, border in ipairs(borders) do
    rex.session.resize_pane(border)
  end
end

rex.action({
  name = "split_here",
  title = "Split Pane in Current Directory",
  args = { direction = "string" },
  run = function(ctx, args)
    split({
      anchor = ctx.block_id,
      direction = args.direction,
      layout = shell_in(pane_directory(ctx.block_id)),
    })
  end,
})

rex.action({
  name = "new_tab_here",
  title = "New Tab in Current Directory",
  run = function(ctx)
    local window, err = rex.session.new_window({
      layout = shell_in(pane_directory(ctx.block_id)),
    })
    if err ~= nil then
      error(err, 0)
    end
    if ctx.client_id then
      rex.client.queue("session.select", {
        session_id = ctx.session_id,
        window_id = window.window_id,
      })
    end
  end,
})

rex.action({
  name = "ide_layout",
  title = "IDE Layout: Editor, Terminal, AI Tool",
  run = function(ctx)
    local editor = ctx.block_id
    local directory = pane_directory(editor)
    local borders = {
      split({
        anchor = editor,
        direction = "horizontal",
        anchor_share = 0.65,
        focus = false,
        layout = shell_in(directory, "source ~/dotfiles/.env >/dev/null 2>&1; ${AI_TOOL:-gemini}\n"),
      }),
      split({
        anchor = editor,
        direction = "vertical",
        anchor_share = 0.7,
        layout = shell_in(directory),
      }),
    }
    rex.block.call(terminal, "write", { block_id = editor, data = "nvim .\r" })
    restore_after_autobalance(borders)
  end,
})

local function bind_after_prefix(key, action, args)
  rex.bind(prefix .. ">" .. key, action, args)
end

for key, direction in pairs({ h = "left", j = "down", k = "up", l = "right" }) do
  rex.bind("ctrl+" .. key, navigate(direction))
  bind_after_prefix("shift+" .. key, "pane.resize", { direction = direction, amount = 5 })
  bind_after_prefix(direction, "pane.focus", { direction = direction })
end

bind_after_prefix(prefix, "pane.send_key", { key = prefix })
bind_after_prefix("r", "client.config.reload")

bind_after_prefix("c", "new_tab_here")
bind_after_prefix("shift+5", "split_here", { direction = "horizontal" })
bind_after_prefix("shift+'", "split_here", { direction = "vertical" })
bind_after_prefix("shift+i", "ide_layout")

bind_after_prefix("n", "client.tab.next")
bind_after_prefix("p", "client.tab.previous")
for index = 1, 9 do
  bind_after_prefix(tostring(index), "client.tab.goto", { index = index })
end
bind_after_prefix(",", "client.tab.rename")
bind_after_prefix("shift+7", "client.tab.close")

bind_after_prefix("z", "pane.zoom")
bind_after_prefix("x", "pane.close")
bind_after_prefix("o", "pane.focus_next")
bind_after_prefix(";", "client.navigate.back")
bind_after_prefix("shift+1", "pane.move_to_new_tab")
bind_after_prefix("shift+e", "pane.balance")
bind_after_prefix("[", "pane.copy_mode.enter")
bind_after_prefix("]", "pane.paste")

bind_after_prefix("s", "session.switch")
bind_after_prefix("w", "pane.go_to")
bind_after_prefix("shift+4", "session.rename")
bind_after_prefix("shift+9", "session.previous")
bind_after_prefix("shift+0", "session.next")
bind_after_prefix("shift+;", "client.palette.toggle")
