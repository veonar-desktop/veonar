return {
  settings = {
    Lua = {
      runtime = {
        version = "LuaJIT",  -- Neovim uses LuaJIT
      },
      workspace = {
        library = vim.api.nvim_get_runtime_file("", true),  -- expose all runtime files
        checkThirdParty = false,  -- stops the "Do you want to configure?" prompt
      },
      diagnostics = {
        globals = { "vim" },  -- so it stops complaining about `vim` being undefined
      },
      telemetry = {
        enable = false,
      },
    }
  }
}
