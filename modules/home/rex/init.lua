-- Rex configuration. Ported from Herdr (tmux-style ctrl+b prefix) and Ghostty.
-- Validate with `rex config check`, apply with `rex config reload`.

local PREFIX = "ctrl+b>"

local function p(key, action, args)
  rex.bind(PREFIX .. key, action, args)
end

-- Press the prefix twice to send a literal ctrl+b to the terminal.
p("ctrl+b", "pane.send_key", { key = "ctrl+b" })

-- Tabs
p("c", "client.tab.new")
p("n", "client.tab.next")
p("p", "client.tab.previous")
p("shift+t", "client.tab.rename")
p("shift+x", "client.tab.close")
for i = 1, 9 do
  p(tostring(i), "client.tab.goto", { index = i })
end

-- Panes
p("v", "pane.split", { direction = "right" })
p("-", "pane.split", { direction = "down" })
p("h", "pane.focus.left")
p("j", "pane.focus.down")
p("k", "pane.focus.up")
p("l", "pane.focus.right")
p("shift+h", "pane.move.left")
p("shift+j", "pane.move.down")
p("shift+k", "pane.move.up")
p("shift+l", "pane.move.right")
p("tab", "pane.focus_next")
p("shift+tab", "pane.focus_previous")
p("z", "pane.zoom")
p("x", "pane.close")

-- Sessions (Herdr workspaces)
p("shift+n", "session.new")
p("shift+w", "session.rename")
p("shift+d", "session.close")
p("w", "session.switch")
p("g", "session.switch")

-- Misc
p("b", "client.sidebar.toggle")
p("shift+r", "client.config.reload")
p("s", "client.settings")
p("shift+/", "client.palette.toggle")

-- Resize mode (ctrl+b r): arrows or h/j/k/l, shift for bigger steps.
rex.mode("resize", { exclusive = true })
p("r", "client.mode.enter", { name = "resize" })
for key, dir in pairs({ left = "left", right = "right", up = "up", down = "down",
                        h = "left", l = "right", k = "up", j = "down" }) do
  rex.bind("resize/" .. key, "pane.resize", { direction = dir })
  rex.bind("resize/shift+" .. key, "pane.resize", { direction = dir, amount = 15 })
end
rex.bind("resize/=", "pane.balance")
rex.bind("resize/enter", "client.mode.exit")

-- Ghostty parity: alt+arrows / alt+hjkl move between panes.
rex.bind("alt+left", "pane.focus.left")
rex.bind("alt+right", "pane.focus.right")
rex.bind("alt+up", "pane.focus.up")
rex.bind("alt+down", "pane.focus.down")
rex.bind("alt+h", "pane.focus_previous")
rex.bind("alt+j", "pane.focus.down")
rex.bind("alt+k", "pane.focus.up")
rex.bind("alt+l", "pane.focus_next")

-- Custom actions ------------------------------------------------------------

local TERMINAL = "com.superlogical.terminal"

-- The focused terminal's reported directory (OSC 7 file:// URL or plain path).
local function terminal_cwd()
  local r = rex.block.call(TERMINAL, "pwd", {})
  local pwd = r and r.pwd
  if not pwd then return nil end
  pwd = pwd:gsub("^file://[^/]*", "")
  return (pwd:gsub("%%(%x%x)", function(h) return string.char(tonumber(h, 16)) end))
end

-- Herdr's prefix+shift+g: new git worktree under ~/git/worktrees/<repo>/
-- opened in a new window. The branch is wt-<timestamp> (no prompt in Lua).
rex.action{
  name = "worktree_new",
  title = "New Git Worktree",
  category = "Git",
  run = function(ctx, args)
    local cwd = terminal_cwd()
    if not cwd then rex.log("warn", "worktree_new: no working directory reported"); return end
    local top = rex.exec({ "git", "rev-parse", "--show-toplevel" }, { cwd = cwd })
    if not (top and top.ok) then rex.log("warn", "worktree_new: not in a git repository"); return end
    local root = top.stdout:gsub("%s+$", "")
    local repo = root:match("([^/]+)$")
    local branch = (args and args.branch) or os.date("wt-%Y%m%d-%H%M%S")
    local dir = os.getenv("HOME") .. "/git/worktrees/" .. repo .. "/" .. branch
    local add = rex.exec({ "git", "worktree", "add", "-b", branch, dir }, { cwd = root })
    if not (add and add.ok) then
      rex.log("error", "worktree_new: " .. (add and add.stderr or "git failed"))
      return
    end
    rex.session.new_window{
      window_label = repo .. ":" .. branch,
      layout = rex.layout.block{
        flavor = TERMINAL .. ".shell",
        options = { cwd = dir },
      },
    }
  end,
}
p("shift+g", "worktree_new")

-- Herdr's prefix+e: open the pane's scrollback in $EDITOR in a new window.
rex.action{
  name = "edit_scrollback",
  title = "Edit Scrollback in $EDITOR",
  run = function(ctx, args)
    local r = rex.block.call(TERMINAL, "format", { format = "text", unwrap = true, trim = true })
    if not (r and r.content) then rex.log("warn", "edit_scrollback: could not read screen"); return end
    local file = os.tmpname()
    local f = io.open(file, "w")
    if not f then rex.log("error", "edit_scrollback: cannot write " .. file); return end
    f:write(r.content)
    f:close()
    rex.session.new_window{
      window_label = "scrollback",
      layout = rex.layout.block{
        flavor = TERMINAL .. ".shell",
        options = {
          command = { "/bin/sh", "-c", 'exec ${EDITOR:-vi} "$1"', "sh", file },
          shell = "none",
        },
      },
    }
  end,
}
p("e", "edit_scrollback")
