-- Open a local or docker-minipc terminal's directory in VS Code.
rex.action{
  name = "open_in_vscode",
  title = "Open in VS Code",
  description = "Open the focused terminal's directory in VS Code",
  keywords = "vscode code editor folder remote ssh",
  run = function(ctx)
    if not ctx.block_id then error("No terminal is focused", 0) end

    local terminal = "com.superlogical.terminal"
    if not ctx.server then
      local process, process_err = rex.block.call(terminal, "process", { block_id = ctx.block_id })
      local foreground = process and process.foreground
      if not foreground then
        error("Could not identify the foreground process: " .. tostring(process_err or "unavailable"), 0)
      end
      if foreground.name == "ssh" or foreground.name == "mosh" or foreground.name == "mosh-client" then
        error("Opening an SSH session inside a local terminal is not supported", 0)
      end
      local path = foreground.cwd
      if not path or path:sub(1, 1) ~= "/" then
        error("Could not determine the local foreground process directory", 0)
      end
      local opened, open_err = rex.exec({
        "/usr/bin/open", "-a", "/Applications/Visual Studio Code.app", path,
      }, { timeout = 10 })
      if not opened then error(tostring(open_err), 0) end
      if not opened.ok then error(opened.stderr ~= "" and opened.stderr or "Could not open VS Code", 0) end
      return
    end

    local result, err = rex.block.call(terminal, "pwd", { block_id = ctx.block_id })
    if not result or not result.pwd or result.pwd == "" then
      error("The terminal has not reported its directory: " .. tostring(err or "OSC 7 unavailable"), 0)
    end

    local host, path = result.pwd:match("^file://([^/]*)(/.*)$")
    if not path then error("The terminal did not report a file URL with a host", 0) end
    path = path:gsub("%%(%x%x)", function(hex)
      return string.char(tonumber(hex, 16))
    end)
    if path:find("%z") then error("Invalid terminal directory", 0) end

    if ctx.server ~= "docker-minipc" or host ~= "vm-docker-minipc" then
      error("This action currently supports Rex sessions on docker-minipc only", 0)
    end

    local helper = os.getenv("HOME") .. "/.config/rex/open-in-vscode.py"
    local launched, launch_err = rex.exec({ "/usr/bin/python3", helper, ctx.session_id, path }, { timeout = 20 })
    if not launched then error(tostring(launch_err), 0) end
    if not launched.ok then error(launched.stderr ~= "" and launched.stderr or "Could not open VS Code", 0) end
  end,
}

rex.bind("alt+cmd+v", "open_in_vscode")
