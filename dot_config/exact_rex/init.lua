-- Managed by chezmoi: edit ~/.local/share/chezmoi/dot_config/exact_rex/init.lua
-- Then: chezmoi apply ~/.config/rex && rex config reload

-- cmd+p: go to an open session, or start one in a project folder.
-- The folders are Muxify's Session Paths (dot_config/exact_muxify/config.yaml).
rex.action{
  name  = "go_to_project",
  title = "Go to Session or Folder…",
  run   = function(ctx)
    local open, err = rex.call("session.list")
    if err then error(err, 0) end

    local items, labels, folders = {}, {}, {}
    for _, session in ipairs(open.sessions) do
      labels[session.label] = true
      if session.session_id ~= ctx.session_id then
        table.insert(items, { id = session.session_id, title = session.label, icon = "terminal", detail = "open" })
      end
    end

    local listed, exec_err = rex.exec({ os.getenv("HOME") .. "/.local/bin/muxify", "session-paths", "--json" })
    if not listed then error(exec_err, 0) end
    if not listed.ok then error(listed.stderr, 0) end
    for _, row in ipairs(rex.json.decode(listed.stdout).rows) do
      if not labels[row.name] then
        folders[row.directory] = row.name
        table.insert(items, { id = row.directory, title = row.name, subtitle = row.directory, icon = "folder" })
      end
    end

    local choice, why = rex.ui.pick{ title = "Go to", placeholder = "Session or folder", items = items }
    if why == "cancelled" then return end
    if not choice then error(why, 0) end

    local session_id = choice
    if folders[choice] then
      local created, create_err = rex.call("session.create", {
        label = folders[choice],
        initial_windows = { {
          layout = rex.layout.block{ flavor = "com.superlogical.terminal.shell", options = { cwd = choice } },
        } },
      })
      if create_err then error(create_err, 0) end
      session_id = created.session_id
    end
    rex.client.queue("session.select", { session_id = session_id })
  end,
}
rex.bind("cmd+p", "go_to_project")

